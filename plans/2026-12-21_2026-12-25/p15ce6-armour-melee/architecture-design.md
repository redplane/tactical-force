# P15ce.6: Armour absorbs only 10 % of knife damage: architecture design

- **Task:** P15ce.6 (`plans/2026-12-21_2026-12-25/p15ce6-armour-melee/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** none (builds on P15cd.2's `tf_damage_kind`, already merged).
- **Branches:** fork `tf/p15ce6-armour-melee` from the latest `tf-base-N`; hl `features/p15ce6-armour-melee`.
- **Status: APPROVED** by the human 2026-12-22: the test change below is approved, Q6.1 and Q6.2 as designed. Build order: 8th.
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> For now, kevlar & kevlar + helmet can only reduce 10% of knife damage. That means kevlar, kevlar + helmet intends to protect user from bullet damage.

Read as the desired rule (confirmed by the human, Q6.1): Kevlar and Kevlar + Helmet absorb only **10 %** of knife damage; bullets
keep the Counter-Strike armour model.

## Goal

A knife hit on an armoured player takes 90 % of its damage from health (today 50 %), Kevlar and Kevlar + Helmet alike.

## Findings (code)

- `CBasePlayer::TakeDamage` passes the damage kind to `tf_armour::Absorb` (`server/player.cpp:395-397`, P15cd.2). `tf_armour::HealthShare`
  (`game_shared/tf_armour.cpp:26-36`) gives Explosion 0.98, Concussion 1.0 and **every other kind, Melee included, the CS ratio 0.5**: a 35-damage
  slash on Kevlar takes 17.5 health, an 80-damage stab 40.
- The knife deals `DMG_SLASH | DMG_NEVERGIB` (`server/tf_player_melee.cpp:146`), which `tf_damage_kind::FromBits` maps to `Kind::Melee`
  (slash or club). A melee hit has the generic hit group, which both armour kinds protect (`tf_armour::Protects`, `tf_armour.cpp:15-24`), so the helmet
  adds nothing over Kevlar: Kevlar and Kevlar + Helmet already behave the same, as the requirement wants.
- The only other `Kind::Melee` source today is the zombie NPC's knife attack (`DMG_SLASH`, `server/npc/npc_zombie.cpp:168`, `:531`); the ballistic
  shield cannot bash (`BALLISTICSHIELD_BASHABLE false`). See Q6.2.

## Decisions

| # | Decision |
|---|---|
| D6.1 | `tf_armour::kMeleeHealthShare = 0.90f` (`[human] 2026-12-22 (P15ce.6)`); `HealthShare( Kind::Melee, … )` returns it whatever the penetration. Bullet and Other keep the CS ratio; Explosion and Concussion unchanged. |
| D6.2 | The armour wears by what it absorbed with the CS bonus, as for explosions: `( damage - health ) * kBonus` (a 35 slash on Kevlar: health -31.5, armour -1.75; an 80 stab: health -72, armour -4). |
| D6.3 | The rule follows the damage kind (one rule per kind, as P15cd.2 D2.7): every melee damage (knife slash and stab, the zombie's knife, a future bash) gets it. See Q6.2. |
| D6.4 | SP / MP: everything is in `CBasePlayer::TakeDamage` and the pure module; humans, bots and the VIP alike. NPCs have no armour. |

## Contract

```cpp
// game_shared/tf_armour.h (P15ce.6)
constexpr float kMeleeHealthShare = 0.90f;	// [human] 2026-12-22: armour absorbs 10 % of melee damage
// HealthShare: Explosion 0.98, Concussion 1.0, Melee 0.90, else min( kRatio * penetration, 1 )
```

## Tests to define

- `client/tf_armour_selftest.cpp`: `HealthShare( Kind::Melee, 1.0f / 5.0f / 0.0f ) == 0.90`; `Absorb( 35, 100, 0, Kevlar, false, 1, Melee )` ->
  health 31.5, armour 98.25; same with KevlarHelmet; head hit group with Kevlar -> not protected (unchanged path); armour 1 and an 80 stab -> armour
  runs out (health 80 - 1 / 0.5 = 78, kind None).
- `server/tf_armour_test.cpp` (`tf_test_armour_hit`): new stage `melee` (`Mode::Direct`, `DMG_SLASH`, 35 and 80, Kevlar and Kevlar + Helmet) compared with
  the model, expected reduced (by 10 %).
- `server/tf_melee_test.cpp` `dslasharmour` stays valid (it expects "less than the full damage", still true).
- Evidence (test build, `TF_LOADOUT_DIR` scratch): SP and a listen server, `tf_test_armour_hit` and `tf_test_melee dslasharmour` pass; a bot with
  Kevlar stabbed and slashed by the host: `TFARMOUR hit ... dmgkind=melee` lines show 90 %. Real-build smoke run.

## Existing tests that must change (approved by the human 2026-12-22)

- `client/tf_armour_selftest.cpp:108-109` (P15cd.2 check "bullet, melee, other keep the CS ratio"): `Near( HealthShare( Kind::Melee, 1.0f ), 0.5f )`
  becomes `0.90f`, and the message drops "melee". It pins exactly the behaviour the human asks to change.

## Files to change (fork)

`game_shared/tf_armour.h`, `.cpp`; `client/tf_armour_selftest.cpp`; `server/tf_armour_test.cpp`; `TACTICAL_FORCE.md` (armour section); hl
`CLAUDE.md` + the three agent wiring blocks: the "Damage kinds and armour (P15cd.2)" bullet gains "and only **10 %** of melee damage (P15ce.6)".

## Decisions of the human (2026-12-22, relayed by the coordinator)

- **Q6.1** Confirmed: armour absorbs 10 % of melee damage (health share 0.90), Kevlar and Kevlar + Helmet alike; bullets keep the CS armour model.
- **Q6.2** Approved as designed: the rule covers all melee damage, the zombie's knife included.

## Done when

Self-tests and stages pass in SP and MP; clean builds; the convention line updated.
