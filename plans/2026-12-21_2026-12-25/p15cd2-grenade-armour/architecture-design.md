# P15cd.2: Armour barely stops an explosive grenade and not a flashbang: architecture design

- **Task:** P15cd.2 (`plans/2026-12-21_2026-12-25/p15cd2-grenade-armour/`). Derived from the human's requirement 2 (2026-12-22). Single-player and
  multiplayer, identical.
- **Depends on:** none. Shares the new pure module `game_shared/tf_damage_kind` with P15cd.3 (knockback): whichever of the two is built first adds it
  with the contract below, the second reuses it unchanged. No other overlap.
- **Branches:** fork `tf/p15cd2-grenade-armour` from the latest `tf-base-N` (tf-base-314 at writing); hl `features/p15cd2-grenade-armour`.
- **Status: BLOCKED — awaiting human confirmation** of the one existing test change (the `blast` stage of `tf_test_armour_hit`, below), which follows
  directly from the human's words. Question Q2.1 (C4 and map explosions) has a stated default and does not block.
- **Author:** architect agent, 2026-12-22. Code read at fork `8bfaca53` (tf-base-314). No production code.

## Goal

Every damage carries a named kind; the armour absorbs about 2 % of explosion damage and nothing of concussion damage; the frag grenade deals explosion
damage and the flashbang concussion damage.

## Findings (code)

- Armour: `CBasePlayer::TakeDamage` (`server/player.cpp:380-405`) calls `tf_armour::Absorb` (`game_shared/tf_armour.cpp:26`) with the CS ratio 0.5
  (health takes half) and bonus 0.5 for every damage except fall and drowning. It does not look at the damage type, so a frag grenade on Kevlar does
  half damage: an M61 (150 at the centre) takes 75 health. This is the "too weak" the human sees.
- Both grenade kinds deal `DMG_BLAST`: `CGrenade::Detonate` passes `DMG_BLAST` (`server/ggrenade.cpp:194/211`) to `CPlayerGrenade::Explode`
  (`server/tf_player_grenade.cpp:352`), which hands it to `TF_FragBlast` (radius damage) and `TF_FlashBlast` (`e->TakeDamage( ..., bitsDamageType |
  DMG_NEVERGIB )`, line 306). The flashbang's up-to-15 damage is therefore halved by armour today.
- A blast reaches `TakeDamage` with the generic hit group (P15az.13, `tf_ballistics::EffectiveHitgroup`), which every armour protects, so the helmet adds
  nothing over Kevlar for a blast: Kevlar and Kevlar + Helmet already behave the same, as the requirement wants.
- `tf_armour::PenetrationFor( weaponId )` is read from the attacker's **active item** (`player.cpp:387`), which for a grenade kill is whatever he holds
  after the throw. It is 1.0 for every weapon (Q-PEN) so it is harmless today; the explosion and concussion rules below do not use it.
- `DMG_SONIC` ("sound pulse shockwave", `game_shared/dmg_types.h:29`) is the Half-Life damage bit for a concussion; TF uses it nowhere. It is not in
  `DMG_SHOWNHUD`, not time-based, and `TraceBleed` ignores it (the flashbang hits through `TakeDamage`, no blood anyway).
- The shield hook (`tf_shield::HookReduces` / `HookKind`, `player.cpp:373`, `tf_shield_server.cpp:607`) takes the blast mask as a parameter: passing
  `DMG_BLAST | DMG_CONCUSSION` keeps the shield's behaviour against the flashbang exactly as today.

## Decisions

| # | Decision |
|---|---|
| D2.1 | New pure module `game_shared/tf_damage_kind.{h,cpp}` (both DLLs): `Kind { Other, Bullet, Melee, Explosion, Concussion }` from the damage bits, masks passed in (no engine header, like `tf_shield::HookReduces`). Priority: concussion, explosion, bullet, melee (slash or club), other. |
| D2.2 | `game_shared/dmg_types.h` gains `#define DMG_CONCUSSION DMG_SONIC` (the name the code uses from now on). `server/tf_damage_bits.h` gives `TF_DamageMasks()` (the five masks) and `TF_DamageBitsFor( Kind )` (Explosion -> `DMG_BLAST`, Concussion -> `DMG_CONCUSSION`, Bullet -> `DMG_BULLET`, Melee -> `DMG_SLASH`, Other -> `DMG_GENERIC`). |
| D2.3 | `tf_grenade::DamageKindFor( BlastKind )`: Frag -> Explosion, Flash -> Concussion (no new `Def` column: the blast kind decides, so a new grenade type cannot get it wrong). `CPlayerGrenade::Explode` uses `TF_DamageBitsFor( DamageKindFor( def->blastKind ))` instead of the `bitsDamageType` it was given (the owner-less fallback without a `Def` keeps `DMG_BLAST`). `TF_FragBlast` therefore deals `DMG_BLAST`, `TF_FlashBlast` `DMG_CONCUSSION`, both `| DMG_NEVERGIB` as today. |
| D2.4 | `tf_armour`: `HealthShare( Kind, penetration )`: Explosion -> `kExplosionHealthShare = 0.98f` (armour absorbs 2 %, the human's "about 2 %"); Concussion -> 1.0 and **no wear** (handled like fall / drowning: the armour is not touched); Bullet, Melee, Other -> the CS `kRatio * penetration` clamped to 1 (unchanged). The wear of what was absorbed keeps the CS bonus: `( damage - health ) * kBonus` (an M61 at the centre on Kevlar: health -147, armour -1.5). Kevlar and Kevlar + Helmet get the same 2 % (a blast is generic). |
| D2.5 | `tf_armour::Absorb` gains a trailing `tf_damage_kind::Kind damageKind = Kind::Other` (the existing callers and tests keep the CS rule); `CBasePlayer::TakeDamage` passes `FromBits( bitsDamageType, TF_DamageMasks())`. The `TFARMOUR hit` dev line gains `dmgkind=<name>`. |
| D2.6 | The shield hook calls pass `DMG_BLAST | DMG_CONCUSSION` as the blast mask (`player.cpp:373`, `tf_shield_server.cpp:607`): the flashbang is reduced by a shield exactly as today. |
| D2.7 | The rule follows the damage kind, not the weapon: every `DMG_BLAST` source (the planted C4 `tf_planted_c4.cpp:304`, `env_explosion`) is explosion damage and gets the 2 %. See Q2.1. |
| D2.8 | SP / MP parity: everything is in `CBasePlayer::TakeDamage` and the shared grenade code; no rules-class code. Bots and the VIP take the same path. NPCs have no armour (unchanged). |

## Open question for the human (does not block; the default is designed)

- **Q2.1** The human named grenades. With D2.7 the planted C4 and map `env_explosion` blasts also lose the 50 % armour cut (armour absorbs 2 %), because
  they deal explosion damage. **Proposed default: yes** (one rule per damage kind; a C4 blast that kills anyway is unaffected; nothing else in TF deals
  `DMG_BLAST`). The alternative is a grenade-only flag, which would make two kinds of "explosion damage".

## Database changes / API changes / Environment variables

None.

## Contract

```cpp
// game_shared/tf_damage_kind.h (P15cd.2 / P15cd.3; pure, both DLLs)
namespace tf_damage_kind
{
enum class Kind : unsigned char { Other = 0, Bullet, Melee, Explosion, Concussion, Count };
struct Masks { int bullet, slash, club, blast, concussion; };	// the engine DMG_ bits, passed in
Kind FromBits( int bits, const Masks &m );	// concussion, then explosion, then bullet, then melee (slash or club), else Other
const char *Name( Kind k );	// "other", "bullet", "melee", "explosion", "concussion"; "" out of range
}

// game_shared/dmg_types.h
#define DMG_CONCUSSION		DMG_SONIC	// P15cd.2: concussion damage (the flashbang)

// server/tf_damage_bits.h (server only)
tf_damage_kind::Masks TF_DamageMasks( void );
int TF_DamageBitsFor( tf_damage_kind::Kind k );

// game_shared/weapons/tf_grenade.h
tf_damage_kind::Kind DamageKindFor( BlastKind k );	// Frag -> Explosion, Flash -> Concussion; Count -> Other

// game_shared/tf_armour.h
constexpr float kExplosionHealthShare = 0.98f;	// [human] 2026-12-22: armour absorbs about 2 % of explosion damage
float HealthShare( tf_damage_kind::Kind k, float penetration );	// Explosion 0.98, Concussion 1, else min( kRatio * penetration, 1 ) (penetration <= 0 -> 1.0)
bool Wears( tf_damage_kind::Kind k );	// false for Concussion
Result Absorb( float damage, float armour, int hitgroup, tf_loadout_choice::ArmorKind kind, bool noArmourDamage, float penetration,
	tf_damage_kind::Kind damageKind = tf_damage_kind::Kind::Other );
```

## Files to create / change (fork `redplane/PrimeXT`)

- Create `game_shared/tf_damage_kind.h`, `.cpp`; add the .cpp to `server/CMakeLists.txt` and `client/CMakeLists.txt` (shared sources list).
- Create `server/tf_damage_bits.h`.
- Change `game_shared/dmg_types.h` (D2.2), `game_shared/tf_armour.h`, `.cpp` (D2.4, D2.5), `game_shared/weapons/tf_grenade.h`, `.cpp` (D2.3),
  `server/tf_player_grenade.cpp` (D2.3), `server/player.cpp` (D2.5, D2.6), `server/tf_shield_server.cpp` (D2.6), `server/util.cpp` (no change needed:
  "Sonic" is already printed for the bit; the dev text may say "Concussion").
- Tests: `client/tf_armour_selftest.cpp`, `client/tf_grenade_selftest.cpp`, new `client/tf_damage_kind_selftest.cpp` (command `tf_damage_kind_selftest`,
  test build only; P15cd.3 adds its knockback tests to the same file), `server/tf_armour_test.cpp`.
- `game/primext/TACTICAL_FORCE.md`: the armour section gets the explosion / concussion rows. hl: gitlink bump, this plan, evidence.

## Tests to define

Client self-tests (test build):
- `tf_damage_kind_selftest` (`client/tf_damage_kind_selftest.cpp`): `FromBits` for each single bit; `DMG_BLAST | DMG_NEVERGIB` -> Explosion;
  `DMG_CONCUSSION | DMG_BLAST` -> Concussion (priority); `DMG_BULLET | DMG_BLAST` -> Explosion; `DMG_SLASH`, `DMG_CLUB` -> Melee; `DMG_FALL`,
  `DMG_GENERIC`, `DMG_DROWN` -> Other; `Name` of every kind and of `Count` ("").
- `tf_armour_selftest`: `HealthShare` for every kind (Explosion 0.98 whatever the penetration, Concussion 1.0, Bullet 0.5, penetration 1.55 -> 0.775,
  huge -> 1.0); `Absorb` 150 explosion on Kevlar 100 -> health 147, armour 98.5; same with the helmet -> same numbers, helmet kept; 15 concussion on
  Kevlar + Helmet 100 -> health 15, armour 100, helmet kept; explosion 150 on armour 1 -> the armour runs out (health 148, armour 0, kind None);
  concussion with armour 0 -> 15; explosion on the legs group (7) -> not protected, 150 (the hit-group rule still applies; a real blast arrives as
  group 0); the default argument gives today's numbers (every existing `Absorb` check unchanged).
- `tf_grenade_selftest`: `DamageKindFor( Frag ) == Explosion`, `DamageKindFor( Flash ) == Concussion`, `Count -> Other`; every row of `tf_grenade::Table`
  (and the dev rows in the test build) maps to Explosion or Concussion; the M61 row is Explosion, the flashbang row Concussion.

Server in-game test `tf_test_armour_hit <client#> <stage> [bot]` (`server/tf_armour_test.cpp`, test build):
- `Apply` passes `FromBits( h.bits, TF_DamageMasks())` to its model `Absorb` call (else the model and the game disagree).
- New stages: `explosion-kevlar`, `explosion-helmet` (100 `DMG_BLAST`, expect health 98, armour 99, `expectReduced` true: 98 < 99), `concussion-kevlar`,
  `concussion-helmet` (15 `DMG_CONCUSSION`, direct, expect health 15, armour 100, not reduced), and `grenade-frag` / `grenade-flash`: a real
  `CPlayerGrenade` of each type spawned 1 m from the client with fuse 0 (the existing `tf_test_give` / dev throw helpers), comparing the health lost
  with and without armour (the armoured loss is >= 97 % of the unarmoured loss for the frag, equal for the flash) and the `TFARMOUR ... dmgkind=` line.
- `all` runs the new stages too; `[bot]` runs them on a bot.

Existing tests that must change (the reason the task is BLOCKED):

| Test | Today | Change | Why |
|---|---|---|---|
| `tf_test_armour_hit` stage `blast` (`server/tf_armour_test.cpp:162`) | expects the CS half (100 on Kevlar -> health 50) through the model `Absorb` without a kind | the model call gets the kind (explosion): expects health 98; the note becomes "explosion: armour absorbs 2 %" | requirement 2 |

`client/tf_shield_selftest.cpp` (hook checks with `DMG_BLAST`) is unchanged: the hook functions are unchanged; only their callers widen the mask.

In-game evidence (test build, `scripts\run.bat`, `TF_LOADOUT_DIR` scratch), SP and MP:
1. SP `+map de_dust2_cz` (or a tf_ test map): `tf_test_armour_hit 1 all` PASS, then the `grenade-frag` / `grenade-flash` stages with armour 0, Kevlar,
   Kevlar + Helmet; log lines `TFARMOUR hit ... dmgkind=explosion health-147.0 armour-1.5` and the flash with no TFARMOUR line (nothing absorbed).
2. MP `+maxplayers 4 +tf_mode classic`, a bot with Kevlar + Helmet: the same stages with `bot`; a real thrown M61 and flashbang next to the bot,
   `TFGREN explode` and `TFARMOUR` lines.
3. Real-build smoke run (quiet engine.log, no Host_Error).

## Done when

The self-tests and `tf_test_armour_hit all` (human and bot, SP and MP) pass; the evidence log shows explosion 98 % and concussion 100 % health loss with
armour; x64 real and test builds are clean; the real-build smoke run is clean; `TACTICAL_FORCE.md` documents the two damage kinds and the armour rows.


## Resolved by the human (2026-12-22, "Approve all")

All questions of this design are resolved as proposed (the designed defaults stand), and the existing-test changes it lists are approved. Decided by the human 2026-12-22.
