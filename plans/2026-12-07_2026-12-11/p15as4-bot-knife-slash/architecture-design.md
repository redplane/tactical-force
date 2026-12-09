# P15as.4: bots slash with the knife (49 against a human player, 35 against bots and NPCs), multiplayer: architecture design

- **Task:** P15as.4 (`plans/2026-12-07_2026-12-11/p15as4-bot-knife-slash/`). Feature: F15as.4 (P15as melee weapons).
  Goal: `../p15as-melee-knife/goal.md` (approved 2026-12-09; Q14 answered: bots slash only, +40 % against a human).
- **Depends on:** P15as.1 (the knife, `tf_player_melee`, `tf_melee::kBotVsHumanMultiplier`), P15as.3 (bots carry the knife; `kClassMelee`; a bot never
  attacks with it until this task).
- **Branches:** fork `tf/p15as4-bot-knife` from the latest `tf-base-N`; hl `features/p15as4-bot-knife`.
- **Status: READY** (after P15as.1 and P15as.3). One existing expectation changes: P15as.3's own placeholder "`canAim` is false for `kClassMelee`" is
  replaced by the melee fight branch (section 5.2). Not BLOCKED.
- **Author:** architect agent, 2026-12-09. No production code.
- **Parity note:** bots exist only in multiplayer (decided by the human 2026-12-03, an exception to the SP/MP parity rule). Everything here is shown in
  MP; single-player NPCs are unchanged.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Where the +40 % is applied | In the one server function every knife hit goes through (`tf_player_melee::ApplyMeleeDamage`, P15as.1), from facts of the hit: the attacker is a bot (`FL_FAKECLIENT`) and the victim is a real player (`IsPlayer()` and not `FL_FAKECLIENT`). It applies to any melee damage a bot deals (bots only slash). | architect |
| D2 | "Bots never stab" | Enforced by the bot: the melee fight branch has no secondary-attack output at all, and a self-test pins it. The weapon itself does not look at its owner (a human stabs). | architect |
| D3 | When a bot holds the knife | Kept to the existing weapon choice, with two small rules so the knife is the weapon "when the bot has no usable gun": a gun with no rounds at all (magazine and reserve 0) is skipped while a melee weapon is carried, and a bot holding a melee weapon switches to any usable gun without the 15-point hysteresis. The knife's rating row stays 0 (never preferred over a usable gun). | architect (the description: no new tactics) |
| D4 | Approaching | Out of reach: the bot moves toward the target (straight at it inside 300 u when the line is clear, else the existing `WalkTo` path); in reach: it stands, faces the target and holds primary attack, so the weapon's own rhythm applies (0.4 s after a hit, 0.35 s after a miss). | architect |

## 1. Goal

A bot with the knife in hand chases an enemy into reach and slashes it with the same animation, sounds, hit rules and rhythm as a player, never stabs,
and its knife does 49 to a human player and 35 to bots and NPCs.

## 2. Database, API, environment

None (no database, no API, no new environment variable). Evidence runs set `TF_LOADOUT_DIR`.

## 3. Design

### 3.1 Pure rules (`game_shared/bot/tf_bot_combat.{h,cpp}`)

```cpp
constexpr float kMeleeChaseDirect = 300.0f;	// u: inside this, with a clear line, the bot runs straight at the target
struct MeleeFireInput { bool canAim, inCone, friendInLine, frozen; float reachDist, reach; };	// reachDist: eye to the target's box (tf_npc_melee::ReachDistance)
struct MeleeFireOutput { bool attack; bool approach; };	// there is no attack2: a bot never stabs (D2)
// attack = canAim && inCone && !friendInLine && !frozen && reachDist <= reach; approach = canAim && reachDist > reach (and not frozen); NaN reachDist -> neither
MeleeFireOutput DecideMeleeFire( const MeleeFireInput &in );
// D3: may this carried weapon be chosen at all? A gun with magazine 0 and reserve 0 is not usable while a melee weapon is carried.
bool WeaponUsable( int weaponClass, int clip, int maxClip, int reserve, bool carriesMelee );
// D3: switch from the weapon in hand to the best one? The usual rule is best >= active + 15; a melee weapon in hand gives way to any usable gun.
bool ShouldSwitchWeapon( int activeClass, float activeScore, int bestClass, float bestScore );
```

`RateWeapon` keeps the P15as.3 row `{ 0, 0, 0 }` for `kClassMelee`.

### 3.2 The fight branch (`server/bot/tf_bot_brain.cpp`)

- `FightStep`: when the weapon in hand is `kClassMelee`, a new `MeleeFightStep( pl, te, dt )` runs instead of the gun path (the P15as.3 guard is
  replaced). It computes `reachDist = tf_npc_melee::ReachDistance( eye, target absmin, target absmax )` from the target entity (`m_targetEnt`; the
  memory position when the entity is gone), `reach = tf_melee::DefFor( id )->slashReach`, the cone and the friend-in-line test as the gun path does,
  and `DecideMeleeFire`.
  - `attack`: `Look` at the target, `Send` with `ButtonsFor( 0, onGround, true /*attack*/, false /*attack2*/, false, false )` and no forward move
    (a small forward push when `reachDist > reach * 0.8` keeps the target from backing out of reach).
  - `approach`: inside `kMeleeChaseDirect` with a clear line, look at the target and run straight at it; else `WalkTo( target position )`.
  - Neither: as the gun path with no shot (keep looking, no buttons).
  - Log (both builds, rate-limited like `TFBOT fire`): `TFBOT melee slot=<n> target=<ent> reach=<u> action=<attack|approach|hold>`.
- `WeaponStep`: candidate filter uses `WeaponUsable`; the switch test uses `ShouldSwitchWeapon`. Nothing else in the bot's weapon choice changes.
- Ladders, water, mid-air: the bot attacks only when `reachDist <= reach` (the same rule; the weapon works the same everywhere, P15as.1).

### 3.3 The damage bonus (`server/tf_player_melee.cpp`, `tf_melee`)

```cpp
// tf_melee (pure)
int BotBonusDamage( int damage, bool attackerIsBot, bool victimIsHumanPlayer );	// both -> round( damage * kBotVsHumanMultiplier ) (35 -> 49); else damage
```

`ApplyMeleeDamage` calls it with `attackerIsBot = FBitSet( pl->pev->flags, FL_FAKECLIENT )` and `victimIsHumanPlayer = target->IsPlayer() &&
!FBitSet( target->pev->flags, FL_FAKECLIENT )`, then `TakeDamage` (armour reduces the 49 like a bullet; friendly fire as bullets). The `TFMELEE`
line gains `bot-bonus=<0|1>`. Several bots slashing one human: each hit is its own call (49 each).

## 4. Files to create / change

Fork: `game_shared/bot/tf_bot_combat.{h,cpp}`, `server/bot/tf_bot_brain.cpp` (and `server/bot/tf_bot.h` for the new member function),
`game_shared/weapons/tf_melee.{h,cpp}` (`BotBonusDamage`), `server/tf_player_melee.cpp`, `client/tf_bot_selftest.cpp`, `client/tf_melee_selftest.cpp`,
`server/tf_melee_test.cpp`, `TACTICAL_FORCE.md` (bots and the knife). hl: plan, evidence.

## 5. Tests to define

### 5.1 New (test build only)

**`client/tf_bot_selftest.cpp`:**
- `TestDecideMeleeFire`: in reach, aimed, in cone -> attack; just out of reach -> approach; in reach but out of cone -> neither (the bot turns
  first); a friend in line -> no attack; frozen -> neither; canAim false -> neither; NaN reach distance -> neither. Static check: `MeleeFireOutput` has
  no attack2 member (`static_assert( sizeof( MeleeFireOutput ) == 2 )` plus a comment), so no code path can make a bot stab.
- `TestWeaponUsable`: a gun with 0 / 0 and a melee weapon carried -> false; 0 / 0 without a melee weapon -> true (the existing behaviour);
  a gun with rounds -> true; a melee weapon -> true.
- `TestShouldSwitchWeapon`: gun to gun keeps the +15 rule; knife in hand and a usable gun rated 5 -> switch; gun in hand and the knife -> never.

**`client/tf_melee_selftest.cpp`:** `TestBotBonusDamage`: (35, bot, human) -> 49; (35, bot, not human) -> 35; (35, human, bot) -> 35;
(35, human, human) -> 35; (1, bot, human) -> 1 (rounding keeps at least the base); `kBotVsHumanMultiplier == 1.4f`.

**`server/tf_melee_test.cpp`, new stages of `tf_test_melee` (MP only; in SP they print `skip: bots are multiplayer only`):**
- `botknife <bot#>`: strips the bot to the knife and puts it in hand (the evidence setup).
- `botduel <bot#> <human#>`: places the bot 3 m from the human, facing; reports the bot's approach, its slashes, the damage per hit from the
  `TFMELEE` lines (49 each, armour 0), the gaps (0.4 / 0.35 s) and `attack2=0` for the whole duel.
- `botvsbot <bot#> <bot#>`: 35 per hit.
- `humanvsbot <human#> <bot#>`: the human's forced slash on a bot: 35.
- `botvsnpc <bot#>` (if a human NPC is present): 35.
- `botidle <bot#>`: a knife-holding bot with no enemy for 5 s: no slash logged.

### 5.2 Existing tests that change

| Test | Change | Why |
|---|---|---|
| P15as.3's bot check "a bot never attacks with a melee weapon" (if written as a self-test) | replaced by `TestDecideMeleeFire` | this task gives bots the slash |

No other existing test changes: the gun path of `FightStep`, `DecideFire` and `RateWeapon` are untouched.

### 5.3 Evidence (test build, MP listen server `+maxplayers 4`, bots added, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

`botknife`, then `botduel` against the human (the log shows 49 per hit, the screenshot a bot slashing in third person), `botvsbot` (35), `humanvsbot`
(35), `botidle` (no slashes), no `attack2` from any bot. Real-build smoke run: a bot with only the knife chases and slashes the human (the
`TFMELEE ... bot-bonus=1 dmg=49` line), no `Host_Error`.

## 6. Done when

Fork PR merged and tagged, hl gitlink bumped; both builds compile; the self-tests pass; the MP evidence shows a bot slashing a human (49), a bot slashing
a bot (35), a human slashing a bot (35) and no bot stab; the real-build smoke run is clean; `TACTICAL_FORCE.md` updated.
