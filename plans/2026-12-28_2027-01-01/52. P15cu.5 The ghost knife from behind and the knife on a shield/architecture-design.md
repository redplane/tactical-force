# P15cu.5 The ghost knife from behind and the knife on a shield - architecture design

- **Task:** 52, P15cu.5, feature F35 (`features.md` section P15cu). Goal Q10 (x 1.5 from behind), Q10a (rear 90 degree arc, a ghost's knife on Special Force in a Ghost match only), Q7b (every knife hit a shield stops or reduces plays the shield-hit sound, every game play, SP and MP). Overrides P15cg.7 (the one-hit kill).
- **Depends on:** none (parallel with 50 and 54).
- **Shares files with:** 50 / 51 (`game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}`, `client/tf_ghost_selftest.cpp`): different functions, merge one at a time (recommended after 50, before or after 51).
- **Needed by:** 53 (the bots aim for the back because it pays), 56.
- **Code read:** PrimeXT `tf-base-451`: `server/tf_player_melee.cpp` (`ApplyMeleeDamage`: the bot bonus, `MeleeKillsAtOnce` / `MeleeHitDamage`, the flesh sound on the attacker, the blood, the zombie infection hook, `TakeDamage( DMG_SLASH | DMG_NEVERGIB )`), `server/tf_ghost_server.cpp` (`MeleeKillsAtOnce`, `IsGhost`, `MatchOn`), `game_shared/tf_ghost_rules.{h,cpp}` (`MeleeOneHitKills`, `MeleeHitDamage`, `kOneHitDamage`), `server/player.cpp` (`TakeDamage` -> `tf_shield_server::FilterDamage` line 399 -> armour), `server/tf_shield_server.{h,cpp}` (`FilterDamage`: the segment attacker eye -> victim centre against the shield box, in hand or on the back, `ReduceDamage`, `HitEffects`: sparks and `UTIL_EmitAmbientSound` of the shield's `HitSound()` at the contact point, `Log`), `game_shared/weapons/tf_shield.h` (`HookKind`, `Kind::Melee`), `game_shared/weapons/tf_melee.{h,cpp}` (`BotBonusDamage`), `server/tf_shield_test.cpp` (stages `melee`, `knife`).
- **Scope:** the back attack: multiplayer only (Ghost match). The knife-on-shield sound: single-player and multiplayer, every game play (SP/MP parity: the player's knife goes through `tf_player_melee` in both, every other melee hit through `FilterDamage` in both; see Tests for the SP evidence).
- **Branches:** PrimeXT `tf/p15cu5-ghost-backstab`; `hl` `features/p15cu5-ghost-backstab`.

## Goal

A ghost's knife does the plain knife damage, x 1.5 when it lands from the victim's rear 90 degrees; and every knife hit that a shield stops or reduces is heard and seen as a shield hit at the contact point.

## Design decisions

| # | Decision |
|---|---|
| D5.1 | **The one-hit kill is removed:** `tf_ghost_rules::MeleeOneHitKills`, `MeleeHitDamage`, `kOneHitDamage` and `tf_ghost_server::MeleeKillsAtOnce` go, with the `TFGHOST onehit` line. |
| D5.2 | **"From behind" (Q10a):** flat (x, y only) vector from the victim's origin to the attacker's eye; the victim's body facing is `pev->angles.y` (yaw, degrees); the angle between that vector and the victim's **backward** direction (yaw + 180) is `RearOffDeg`; behind = `RearOffDeg <= 45` (inclusive, 1e-3 degree tolerance); the attacker exactly on the victim's spot (flat distance < 1 u) or a NaN input is not behind. The victim's pitch, crouch and the height difference are ignored. Evaluated **at the moment the hit lands** (in `ApplyMeleeDamage`, after the trace), slash and stab alike. |
| D5.3 | **Who gets x 1.5:** only a living ghost's knife (`tf_ghost_server::IsGhost( attacker )`) on a living **player** of the Special Force team, in a Ghost match (`MatchOn()`), from behind. Every other knife (a Special Force knife, any knife in another game play, a zombie's or the nemesis's hand, a ghost's knife on a hostage or on a Rebel) is unchanged (AC4). |
| D5.4 | **Order (decided):** the knife's damage (slash 35, stab up to 80 by charge) -> the bot bonus (`BotBonusDamage`, 35 -> 42) -> **x 1.5** -> the shield (`ReduceDamage`, P15az.6) -> the armour (90 % of melee to health, in `TakeDamage`). The value stays a **float** from the multiplier on (52.5 for a slash, 120 for a full stab; a bot 63 / 144), so a slash from behind through Kevlar takes 47.25 HP (`dealt` 47, AC2) and a full stab 108 (kills 100 HP). The blood amount uses the knife's own damage before the multiplier (as the old one-hit kill did). |
| D5.5 | **The knife on a shield (Q7b):** the shield check of a melee hit moves from `TakeDamage`'s `FilterDamage` into `ApplyMeleeDamage`, before any sound: `tf_shield_server::MeleeOnShield( victim, attacker, damage, out )` runs the same segment test (attacker eye -> victim centre against the victim's shield box, in hand **or on the back**). When it crosses: the shield-hit effects play at the contact point (`HitEffects`: sparks + the shield's `HitSound()` as a positional sound, heard by everyone, in SP and MP), the `TFSHIELD hit ... kind=melee` line is logged, and the damage becomes `ReduceDamage( damage, reduction )`. Then: everything stopped (0 left) -> **no flesh sound, no blood**, no `TakeDamage`; something left -> the flesh sound, the blood and `TakeDamage` with the rest. `TakeDamage` is called inside a `tf_shield_server::MeleeFiltered` scope so `FilterDamage` does not reduce or play the effects a second time (blasts still go through `FilterDamage` as today). A knife hit that misses the shield plays the flesh sound only (AC5). The zombie infection hook keeps its place after the shield (a zombie never meets a shield: Zombie matches have none). |
| D5.6 | **Log (both builds):** one line per ghost knife hit on a Special Force player: `TFGHOST knife attacker=<n> victim=<n> kind=<slash|stab> angle=<deg> behind=<0|1> mult=<1.0|1.5> base=<d> after-shield=<d> hp=<before>-><after>` (the angle is `RearOffDeg`). Task 53 measures its back-attack share from these lines. |

## Database changes

None.

## API changes

None.

## Environment variables

None.

## Contract

```cpp
// game_shared/tf_ghost_rules.h (replaces the P15cg.7 block)
// ---- P15cu.5 (Q10, Q10a): a ghost's knife from behind ----
constexpr float kBackArcHalfDeg = 45.0f;	// the rear 90 degree arc (inclusive)
constexpr float kBackMultiplier = 1.5f;
// the flat angle (degrees, 0..180) between the victim's backward direction and the direction victim -> attacker; NaN inputs or a flat distance < 1 u -> 180
float RearOffDeg( float victimYawDeg, float victimX, float victimY, float attackerX, float attackerY );
bool FromBehind( float rearOffDeg );		// rearOffDeg <= kBackArcHalfDeg + 1e-3; NaN false
// D5.3: ghostMatch, attackerIsLivingGhost, victimTeam (tf_teams::Team as int), victimIsPlayer, behind -> kBackMultiplier, else 1.0
float KnifeMultiplier( bool ghostMatch, bool attackerIsLivingGhost, int victimTeam, bool victimIsPlayer, bool behind );

// server/tf_ghost_server.h (replaces MeleeKillsAtOnce)
// the multiplier of this melee hit (1.0 or 1.5) and the flat angle used; logs nothing (the melee code logs D5.6)
float KnifeMultiplierFor( const CBasePlayer *attacker, const CBaseEntity *target, float &rearOffDeg );

// server/tf_shield_server.h
struct MeleeStop { bool crossed; Vector point; tf_shield::Carry carry; int reduction; float before, after; };
// D5.5: the victim's shield against a melee hit of `attacker` carrying `damage`; crossed = the segment attacker eye -> victim centre crosses his shield box; plays HitEffects and logs
// "TFSHIELD hit ... kind=melee" when crossed. False (crossed false, after = damage) when the victim has no shield box or is not a player.
bool MeleeOnShield( CBaseEntity *victim, CBasePlayer *attacker, float damage, MeleeStop &out );
struct MeleeFiltered { MeleeFiltered(); ~MeleeFiltered(); };	// while one is open, FilterDamage leaves DMG_SLASH / DMG_CLUB damage alone (the melee code applied the shield)

// server/tf_player_melee.cpp: ApplyMeleeDamage( ... int damage ... ) keeps its signature; inside: float dmg = BotBonusDamage(...) * KnifeMultiplierFor(...); MeleeOnShield; sounds; TakeDamage( dmg after the shield ) in a MeleeFiltered scope
```

## Tests to define

- `client/tf_ghost_selftest.cpp`:
  - **`TestMeleeOneHit`**: deleted (P15cg.7 removed), replaced by:
  - **`TestGhostBackArc`** (new): victim at (0,0) facing yaw 0 (east): an attacker at (-100, 0) -> 0 degrees, behind; at 30, 44, 45 (inclusive), 46, 90 and 180 degrees off straight behind (points on a 100 u circle) -> behind true, true, true, false, false, false (AC3); the same with the victim's yaw 90 and 270 rotated accordingly; an attacker 100 u above the victim at the same flat spot plus 50 u behind -> behind (height ignored); attacker on the victim's spot -> 180, not behind; NaN yaw -> not behind.
  - **`TestGhostKnifeMultiplier`** (new): 1.5 only for (Ghost match, living ghost attacker, victim team 2, victim a player, behind); 1.0 when any one of them is false (outside a Ghost match, a Special Force attacker, a Rebel victim, a hostage victim (not a player), not behind).
  - **`TestGhostKnifeDamageOrder`** (new, pure arithmetic of D5.4 using `BotBonusDamage`, `KnifeMultiplier`, `tf_shield::ReduceDamage` and the armour health share `tf_armour::kMeleeHealthShare`): slash front 35 -> 31.5 through Kevlar; slash behind 52.5 -> 47.25; full stab front 80 -> 72; behind 120 -> 108; behind without armour 120; a bot slash behind 63, stab 144; a full stab from behind into a back-carried shield (reduction 80): 120 -> 40 -> 36 through armour; a slash from the front into a shield in hand: 35 -> 0.
- `server/tf_shield_test.cpp` (`tf_test_shield`):
  - **`knife`** (extended, existing expectations kept): each case also asserts one `TFSHIELD fx ... sound=<the shield hit sound>` line per stopped or reduced hit and, for a hit stopped to 0, no flesh sound (a test-build counter of the melee sound choice, `tf_player_melee::DevLastSound()` = `shield`, `shield+flesh`, `flesh`, `wall`); a `body` case (the line misses the box) -> `flesh` only.
  - new **`knifeback <attacker#>`**: the shield on the holder's back, a full stab from straight behind: `shield+flesh`, the holder loses (120 - 80) x 0.9 = 36 in a Ghost match with a ghost attacker, (80 - 80) = 0 -> `shield` only with a plain knife (no multiplier, the shield stops all 80).
  - **Single-player (SP/MP parity of the sound):** every melee hit that is not a player's knife (an NPC's claws, the `melee` probe stage) still goes through `FilterDamage` (no `MeleeFiltered` scope is open), which keeps playing the shield effects; the player's knife goes through `MeleeOnShield`. Both paths are the same code in SP and MP. The SP evidence runs `tf_test_shield melee front box stopped` and `melee behind box ...` with the local player holding the shield (`tf_test_give weapon_ballisticshield`; the stage already works without a second client when its attacker is the probe) and shows the `TFSHIELD fx ... sound=` lines; the developer removes the stage's multiplayer-only guard if it has one (the probe needs no client). A player's knife on a shield cannot happen in SP (no NPC carries a shield), which is why the SP case uses the probe.

- `server/tf_ghost_test.cpp` (`tf_test_ghost`), new **`backstab <front|behind|arc> [bot]`** (AC1-AC3): a Special Force bot dummy with 100 HP and Kevlar is placed and faced; the human ghost (or a ghost bot with `bot`) slashes and stabs (full charge) from the front and from straight behind; `arc` places the attacker at 30, 44, 46 and 90 degrees off straight behind and checks the multiplier from the `TFGHOST knife` lines; the dummy crouched and looking up gives the same results. PASS / FAIL per case.
- `server/bot/tf_bot_ghost_rebel_test.cpp`: the dummy's `health = 1000000` (P15cj.1 one-hit) stays as it is (a comment update only: no expectation changes).
- **Evidence (manual):** Ghost on de_ with a human ghost and Special Force bots: AC1, AC2 (front / behind, slash / stab), AC4 (a Special Force knife on a ghost, a Default-match knife, a zombie hand in a Zombie match, a ghost knife on a hostage on cs_: `mult=1.0` / no line); AC5 in MP (a bot knifes a human holding the shield in hand and on the back) and SP (above): the sound heard (the evidence lists the `TFSHIELD fx` lines and a short clip with sound recorded by `scripts\record-clip.ps1` where the desktop can be captured); kill feed, kill cam and score of a ghost knife kill unchanged; a real-build smoke run.

### Existing tests that must change (direct consequence of Q10, ordered by the description's AC6)

| Test | Change | Decision |
|---|---|---|
| `client/tf_ghost_selftest.cpp` `TestMeleeOneHit` | deleted, replaced by `TestGhostBackArc`, `TestGhostKnifeMultiplier`, `TestGhostKnifeDamageOrder` | Q10 (P15cg.7 removed) |

No `tf_test_shield` expectation changes: the reductions are the same, the effects move from `FilterDamage` to the melee code for melee only and are still played once per stopped hit.

## Files to create / change (PrimeXT)

- Change: `game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}`, `server/tf_player_melee.{h,cpp}` (and its test-build `DevLastSound`), `server/tf_shield_server.{h,cpp}`, `server/tf_shield_test.cpp`, `server/tf_ghost_test.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp` (comment), `client/tf_ghost_selftest.cpp`, `TACTICAL_FORCE.md` (Ghost: "The ghost knife from behind (P15cu.5)", P15cg.7 marked replaced; Shield: "a knife on a shield plays the shield hit (P15cu.5)").
- `hl`: `evidence.md`, small images, the gitlink.

## Done when

Tests pass, the evidence shows AC1-AC6 (SP and MP for the sound), clean x64 real and test builds, a real-build smoke run, PR merged, tag and gitlink bumped.

## Status

**Ready.** The one test change is ordered by the approved description (AC6).
