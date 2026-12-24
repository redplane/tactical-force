# P15cj.1 - Ghosts carry the shield and the flashbang and use them; a living ghost is immune to concussion - architecture design

**Status: CONFIRMED (human 2026-12-24: "Approve all")**. Q1 to Q9 are answered with the architect's defaults, the change to the existing self-test check (section 7.3), the changed P15cf.10 evidence expectation and the CLAUDE.md / agent-wiring sentence (section 9) are approved. BLOCKED status cleared.
Nothing in this design is implemented yet; the developer's plan is `implementation-plan.md`.

- **Task:** `p15cj1-ghost-shield-flash-bots` (P15cj.1, feature F15cj.1: not yet in `features.md` / `goal.md`; the product-owner adds it).
- **Depends on:** P15cf.6 (Ghost equipment), P15cf.10 (Rebel ghost bots), P15cf.11 (ghost run 250), P15cg.4 (shield: ghosts only), P15cg.6 (shield ghost
  invisible), P15cg.7 (one-hit kill), P15cd.2 (damage kinds), P15ba.8 / P15bb.6 (bots and the shield), P15ba.10 / P15ba.11 (the bot grenade planner).
- **Goal:** the ghosts really carry and use the shield (70 % of the ghost bots) and the flashbang (every ghost bot, before every charge), each bot
  personality approaches the Special Force with the shield its own way, and a living ghost is immune to concussion (flashbang) damage and blinding.
- **Single-player / multiplayer:** Ghost is multiplayer only (P15cf decision 14) and bots are multiplayer only (bots-MP-only exception). Every rule below is
  keyed on `tf_ghost_server::MatchOn()` / `IsGhost()`, which are false in single-player, so single-player is unchanged by construction; a single-player
  smoke run shows it.

---

## 0. QUESTIONS (all answered, human 2026-12-24: "Approve all" = every default below accepted)

| # | Question | Architect's default (used in this design) | Answer |
|---|----------|-------------------------------------------|--------|
| Q1 | "conclusion damage" = **concussion** damage (P15cd.2: the flashbang's kind, `DMG_CONCUSSION` = `DMG_SONIC`)? | Yes, concussion. | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q2 | Who is immune: only a **living ghost** (a Rebel of a Ghost match, alive, not observing), or every Rebel-side player? | Only a living ghost (`tf_ghost_server::IsGhost`). A dead or spectating Rebel is not hit by anything anyway; the Special Force and every other game play are unchanged. Immunity covers every flashbang (his own, a teammate's, a Special Force player's) and any other concussion source. | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q3 | The 70 %: only the **ghost bots**, or also the **human ghosts**? Today (P15cf.6) a human ghost carries a shield only when his loadout profile holds one, and nothing is added otherwise. | Bots only. A human ghost keeps his loadout rule; he is not counted in the 70 %. Alternative B: every human ghost without a shield in his loadout gets one with a 70 % roll at each spawn (overrides the "nothing is added" rule of P15cf.6). Alternative C: the 70 % counts every ghost, humans with a loadout shield count as carriers, bots fill the rest. | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q4 | The 70 % on **as_** maps: today a ghost may not carry a shield on as_ (the VIP ban, P15ba.4 / P15cf.6). Keep it? | Keep it: on as_ maps no ghost carries a shield (0 %). | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q5 | "aggressive bot will approach the special force by equip shield as backweapon when head it back to special force": which of the two? **A**: the aggressive bot holds the knife, the shield stays on its back, and **while closing in it keeps its back (the shield) turned toward the Special Force player** (it moves backward toward him, turning round only for the charge). **B**: the aggressive bot holds the knife and simply walks or runs at him face on, the shield on its back only covering it when it turns away (flee, circle, after a strike). | **A** (the literal reading: "approach ... heading its back to the Special Force"). Under A the bullets of a Special Force player who sees it coming hit the back shield. | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q6 | "aggressive / defensive / neutral" = the bot personality `tf_bot::Personality` **Rusher / Careful / Normal**? (The Zombie match already names them so: `tf_bot::ZombieTraitName`.) | Yes. | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q7 | A defensive or neutral bot holds the shield in hand while approaching; to kill it must switch to the knife (the ballistic shield has no bash yet, `CBasePlayerShield::Bash` is empty). Is "switch to the knife for the final charge" right? | Yes: it keeps the shield up until the flashbang is thrown (or, with no flashbang, until it is within `kGhostShieldDropM` 4 m of the target), then draws the knife and charges (the shield goes on its back). | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q8 | "Bot must use flashgrenade to approach special force": every ghost bot carries **1** flashbang today (`tf_ghost_rules::kGhostBotFlashbangs`, P15cf.6 decision 17), so it can flash only its first approach of a round. Raise it to **2** (the bot carry cap `tf_bot::kBotGrenadeCarry`)? | Keep 1 (the human named 1 in P15cf.6); the human may say 2. | **Answered 2026-12-24, human: Approve all (default accepted).** |
| Q9 | A flashbang no longer blinds a ghost, so a Special Force bot's flashbang thrown at a ghost is wasted. Should Special Force bots stop throwing flashbangs at ghosts (frags still allowed)? | Yes (D9, a small change in the bot grenade planner). | **Answered 2026-12-24, human: Approve all (default accepted).** |

Also for the product-owner: this folder has no product-owner pass; `features.md` / `goal.md` need the P15cj section and the human's answers.

---

## 1. Root cause of "I didn't see ghost equip shield and flashgrenade" (item 1)

Found by reading the code at `tf-base-359` (not yet confirmed by a run on cs_italy_cz; the evidence run in section 8 records it with log lines):

1. **Shield (ghost bots): by design, never.** P15cf.6 (decision 17: "a Rebel bot carries the knife and 1 flashbang, no shield, no gun") and P15cg.4 shut
   the shield out of every ghost bot in five places: `GiveBotKit` returns before the shield branch for a Rebel (`server/bot/tf_bot_manager.cpp:219`),
   `ShieldBotsAllowed( ..., ghostMatch = true )` is false for the whole match (`game_shared/bot/tf_bot_shieldcarry.cpp:15`, via `ShieldsOn`,
   `tf_bot_manager.cpp:93`), the round carrier pick marks every Rebel as `isVip` so it is never picked (`tf_bot_manager.cpp:1132`), and the pick-up of a
   dropped shield is `banned` for a Rebel bot (`tf_bot_manager.cpp:1196`). The self-test pins it (`server/tf_ghost_test.cpp:122`).
2. **Shield (human ghosts):** a human ghost gets a shield only when his loadout profile holds one (`tf_ghost_rules::FilterLoadout`); a profile with a gun
   in the Primary slot loses it and nothing replaces it. If the human played the Rebel side with a gun profile, he had no shield.
3. **Flashbang (ghost bots): carried, practically never thrown.** Every ghost bot is given exactly 1 flashbang (`GiveRoundGrenades`,
   `BotGrenadeCounts( ..., ghostRebel )`), but:
   - P15cf.10 D10.7 plans the flash only in the first `kFlashDecide` 0.7 s of a charge, and only when the target already sees the bot or has another
     Special Force player within 20 m (`server/bot/tf_bot_ghost_run.cpp:752`), while a charge normally starts precisely when the target does **not** see the
     bot (`GhostAttackSafe`); the two conditions rarely meet.
   - Then the generic planner rolls the P15cf.5 throw chance (`ThrowChance`, 0.4 for an easy bot, `tf_bot_grenade_run.cpp:799`).
   - Then the landing must be **out of the thrower's own sight or farther than the flash radius 15 m from its eye** and away from every teammate's eye
     (`tf_bot::PickFlashLanding`, `game_shared/bot/tf_bot_grenade.cpp:161-164`, and the `impactSafe` test in `tf_bot_grenade_run.cpp` around line 505).
     A ghost charges from within `kChargeM` 10 m and the landing is next to its target, i.e. less than 15 m from its own eye: the landing is refused
     unless a wall stands between them. **This self-safety rule is the main reason no ghost bot ever throws its flashbang.**
   - Within `kFlashWaitMax` 2 s the charge goes on without it.
4. **Seeing it:** a ghost is drawn at 5 to 10 % opacity (not at all when still, P15cf.7), and a bot holds the flashbang only for the throw; even a thrown
   flashbang is hard to notice. A shield on a ghost is just as faint (P15cg.6). The evidence of this task therefore relies on log lines and on
   `tf_dev_ghost_reveal 1` screenshots.

**Unknown until the evidence run:** which side the human played on cs_italy_cz and what his loadout profile held (the human's `%APPDATA%` profile and his
game logs were not read). The evidence run logs `TFGHOST bot-equip` and the throw statistics (`TFBOT grenade-stats ... flash-cand=...`) on cs_italy_cz to
confirm points 1 and 3.

---

## 2. Database changes

None (no database).

## 3. API changes

None (no HTTP API). Network: none (no new user message, no new physics key; the shield on the back and in hand are drawn by the existing P13e / P15az code).

## 4. Environment variables

None. (Evidence runs keep `TF_LOADOUT_DIR` and `TF_EXPECT_KIND=test`, as every evidence run.)

---

## 5. Design decisions

| ID | Decision |
|----|----------|
| **D1** Immunity rule (pure) | `tf_ghost_rules::ConcussionImmune( bool livingGhost, int damageKind )`: true only for a living ghost and `tf_damage_kind::Kind::Concussion` (the kind `tf_damage_kind::FromBits` gives for the damage bits; a mixed bit set follows `FromBits`' precedence, so a blast that also carries `DMG_CONCUSSION` stays an explosion). NaN-free, no engine calls. |
| **D2** Immunity: damage | `tf_ghost_server::ImmuneToDamage( const CBasePlayer *pl, int bitsDamageType )` = `ConcussionImmune( IsGhost( pl ), FromBits( bits, TF_DamageMasks()) )`. Called **first** in `CBasePlayer::TakeDamage` (`server/player.cpp`), before the bot hit note (`tf_bot_manager::OnDamaged`), so an immune ghost bot does not "feel" the hit either: return 0, no health, no armour wear, no pain sound, no punch, no knockback, no damage message. Log (both builds, `at_console`, rate-limited to one per player per second): `TFGHOST immune player=<n> kind=concussion dmg=<d>`. |
| **D3** Immunity: the eyes | In `TF_FlashBlast` (`server/tf_player_grenade.cpp`) the eye loop skips a player for whom `tf_ghost_server::IsGhost( pl )`: no `TF_ApplyFlash` (white flash, afterimage, tinnitus, the minimap "flashed" state of `tf_radar_server::IsFlashed`), no `tf_bot_manager::OnPlayerFlashed` (a ghost bot is never blind). Log `TFFLASH immune ent=<n> why=ghost` at `at_aiconsole` (beside the existing `TFFLASH hit` lines). The body loop is unchanged: its `TakeDamage` is refused by D2. Special Force players, dead / spectating players and every other game play are unchanged. |
| **D4** The 70 % (pure) | `tf_ghost_rules::kGhostShieldShare = 0.70f`; `int GhostShieldCount( int rebelBots, bool shieldAllowed )` = `shieldAllowed ? (int)floorf( 0.70f * rebelBots + 0.5f ) : 0`, clamped to `0..rebelBots` (negative -> 0). Examples: 1 -> 1, 2 -> 1, 3 -> 2, 4 -> 3, 5 -> 4, 10 -> 7. `shieldAllowed` = `ShieldAllowedOn( map )` (false on as_, Q4). Human ghosts are not counted (Q3). |
| **D5** Who carries (server) | **Round start** (Ghost always plays rounds): after the Special Force draw, `tf_bot_manager` builds the candidates = the living Rebel bots (not kicking), picks `GhostShieldCount( n, ShieldAllowed() )` of them uniformly without repeat (`tf_bot::PickCarriers`; the C4 carrier is **not** excluded for ghosts: new field use `carriesC4 = false` for Rebel candidates, since a ghost plants with the shield on his back) and marks them in a ghost-carrier table separate from the Special Force one (`g_roundCarrier` stays the Special Force's and stays empty in Ghost, P15cg.4). **A spawn outside the round start** (a bot added mid-round): it takes the shield while the living ghost-bot carriers are fewer than `GhostShieldCount( living Rebel bots including him )` (`tf_bot::SpawnTakesShield`). **A dropped shield** (a dead ghost's): a Rebel bot may pick it up when `tf_bot::MayPickUpShield` passes with `banned = !ShieldAllowed()` and the ghost count (instead of today's `banned = IsGhostTeam`). Special Force bots: unchanged (`ShieldBotsAllowed( ..., ghostMatch )` stays false for them; `TestShieldBotsInGhost` keeps passing). Log per round: `TFGHOST bot-shield round=<r> rebels=<n> count=<k> carriers=<list> allowed=<0|1>`. |
| **D6** The ghost shield kit | `CTfBot::GiveGhostShieldKit( pl, why )` (`server/bot/tf_bot_loadout_run.cpp`): gives `weapon_ballisticshield` within the existing bot grant (`tf_vip_server::GrantScope`, so `WeaponBanned` / `CanHavePlayerItem` let it in) **without selecting it**: the knife stays in hand (the shield is drawn on the back, P13e / P15cg.6). The posture (D8) decides when it is raised. `GiveBotKit` calls it for a ghost carrier in place of today's early return; the gun / armour / grenade rules of P15cf.6 are unchanged. Log `TFGHOST bot-equip slot=<n> shield=<0|1> flash=<k> trait=<aggressive|neutral|defensive> style=<back|front|none> why=<round|spawn>`. |
| **D7** Shield style (pure) | `tf_bot::GhostShieldStyle : unsigned char { None = 0, Back, Front }`; `GhostShieldStyleFor( bool carriesShield, Personality p )`: no shield -> None; `Rusher` (aggressive) -> Back; `Normal` (neutral) and `Careful` (defensive) -> Front (Q6). The trait name for logs is `tf_bot::TraitName( Personality )` ("neutral" "aggressive" "defensive"), moved from `ZombieTraitName` into `tf_bot_profile` (the zombie name stays as a thin forward so P15ci logs and tests are unchanged). A Zombie match's drifted personality is irrelevant here (Ghost and Zombie never run together). |
| **D8** The approach (pure step + server) | A ghost bot is **approaching** when it has an attack target (`m_gr.atkTarget`, Seen within 0.6 s) within `kGhostApproachM` 20 m (= `kSafeRunM`) and is not fleeing. New pure function `tf_bot::GhostApproachStep NextGhostApproach( const GhostApproachIn &in )` with `GhostApproachIn { GhostShieldStyle style; bool hasFlash, flashDone, flashWaiting; float distU; bool attackSafe; bool targetAware; }` and the result `enum class GhostApproachStep : unsigned char { Stalk = 0, ShieldFront, ShieldBack, Flash, Charge }`, first match wins: (1) `flashWaiting` -> Flash (wait for the burst); (2) `hasFlash && !flashDone && distU <= kGhostFlashM` -> Flash; (3) `attackSafe && (flashDone || !hasFlash)` -> Charge; (4) style Front and `distU > kGhostShieldDropM` -> ShieldFront; style Front and `distU <= kGhostShieldDropM` -> Charge; (5) style Back and `targetAware` -> ShieldBack; (6) otherwise -> Stalk (P15cf.10 unchanged: stalk to his back, wait or circle). NaN distance -> Stalk. Constants: `kGhostApproachM = 20 m`, `kGhostFlashM = 12 m` (the flashbang's throw range `FLASHBANG_THROW_RANGE_M`), `kGhostShieldDropM = 4 m` (Q7), `kGhostFlashWaitMax = 3.0 s` (the throw animation plus the 1.5 s fuse; replaces the 2 s of D10.7 for the ghost charge), `kGhostFlashSearchS = 2.0 s` (no landing found in this time -> `flashDone` with `why=no-landing`). **Server** (`server/bot/tf_bot_ghost_run.cpp`, `GhostRebelBrain` / `GhostRebelMove`): ShieldFront = the shield raised (select `weapon_ballisticshield`, the posture lock `m_shieldUp`), `SetFace( true, target )`, walk the path toward the target (the P15cf.11 walk / run rules unchanged); ShieldBack = the knife in hand, the face **away** from the target (`Face.away`, D10), walk the path toward him (it moves backward; Q5 A); Flash = D11; Charge = the knife in hand (a raised shield is lowered: the knife is selected, the shield goes on the back), face the target, run and strike (`MeleeFightStep`, the one-hit kill of P15cg.7). A target that is aware and facing it no longer stops a shield carrier or a bot with a flashbang (the P15cf.10 wait / circle stays only for a bot with neither). Flee (P15cf.10 D10.8) wins over the approach; on a flee a raised shield is lowered (the knife in hand, the shield on the back covers it while it runs away). Log on change: `TFBOT ghost-approach slot=<n> target=<t> step=<stalk|shield-front|shield-back|flash|charge> style=<...> dist=<m>`. |
| **D9** Special Force bots and ghosts (Q9) | In `CTfBot::GrenadeStep`, when the opportunity's target (`o.ent`) is a living ghost, `in.hasFlash = false` for that opportunity (pure `tf_bot::FlashUseful( bool targetImmune )` = `!targetImmune`); a frag decision is unchanged. Counted in the grenade stats (`flash-no=immune:<k>`). |
| **D10** Facing away | `CTfBot::Face` gets `bool away = false`; `SetFace( on, ent, pos, away = false )`. Where the look yaw is computed from `m_face` (`server/bot/tf_bot.cpp` around line 662 and `server/bot/tf_bot_brain.cpp:148`), `away` adds 180 degrees to the face yaw before `tf_bot::FacedLookYaw` (the pitch is level). Every current caller passes nothing and is unchanged. |
| **D11** The forced flash | When D8 gives Flash and no throw is active, the ghost bot asks the planner for a `Opportunity::GhostCharge` on the target (as today) but **forced**: (a) no `ThrowChance` roll (won = true) and no `ThrowCooldownFor` / team-spot cooldown for this opportunity; (b) the P15cf.10 "aware or another Special Force player within 20 m" condition is dropped; (c) the landing search ignores the thrower's own eye and its teammates' eyes, since they are immune (D1): `tf_bot::PickFlashLanding( c, n, radius, bool throwerImmune = false )` skips the `botEyeBlocked / botEyeDist` and `teammateClearWithin` tests when `throwerImmune`; the `impactSafe` test in `tf_bot_grenade_run.cpp` is skipped the same way; `enemyEyeClear` and `reachable` still apply. The bot waits still, facing the target, while the throw runs (as today) and charges when the flashbang has burst or after `kGhostFlashWaitMax`. A ghost bot with the shield raised switches to the flashbang for the throw (the throw task's own switch; the shield goes on the back) and then to the knife for the charge. Logs: the existing `TFBOT ghost-flash slot= target=`, plus `TFBOT ghost-flash slot= target= skipped why=no-landing|no-flash`. |
| **D12** What does not change | The ghost visibility (P15cf.7, P15cg.2, P15cg.6), speeds (P15cf.11: a shield ghost runs 199.2 u/s, walks 68.75), the one-hit kill (P15cg.7), the human ghost's loadout filter (P15cf.6, unless Q3 says otherwise), the Special Force shield ban (P15cg.4), the as_ ban, Special Force bot behaviour except D9, every other game play, NPCs, single-player. `tf_version.h` untouched. No change to the FGD, the loadout catalogue, the ballistics table or the weapon registry (no new weapon). |

---

## 6. Contract (signatures only)

```cpp
// game_shared/tf_ghost_rules.h  (namespace tf_ghost_rules)
bool ConcussionImmune( bool livingGhost, int damageKind );		// D1: damageKind = (int)tf_damage_kind::Kind
constexpr float kGhostShieldShare = 0.70f;				// D4 (human 2026-12-24: "70% ghost will carry shield")
int GhostShieldCount( int rebelBots, bool shieldAllowed );		// D4

// game_shared/bot/tf_bot_profile.h  (namespace tf_bot)
const char *TraitName( Personality p );					// D7: "neutral" "aggressive" "defensive"; "?" otherwise

// game_shared/bot/tf_bot_ghost.h  (namespace tf_bot)
enum class GhostShieldStyle : unsigned char { None = 0, Back, Front };
GhostShieldStyle GhostShieldStyleFor( bool carriesShield, Personality p );	// D7
const char *GhostShieldStyleName( GhostShieldStyle s );			// "none" "back" "front"
constexpr float kGhostApproachM = 20.0f, kGhostFlashM = 12.0f, kGhostShieldDropM = 4.0f, kGhostFlashWaitMax = 3.0f, kGhostFlashSearchS = 2.0f;
enum class GhostApproachStep : unsigned char { Stalk = 0, ShieldFront, ShieldBack, Flash, Charge };
struct GhostApproachIn { GhostShieldStyle style; bool hasFlash, flashDone, flashWaiting; float distU; bool attackSafe, targetAware; };
GhostApproachStep NextGhostApproach( const GhostApproachIn &in );		// D8
const char *GhostApproachStepName( GhostApproachStep s );		// "stalk" "shield-front" "shield-back" "flash" "charge"

// game_shared/bot/tf_bot_grenade.h  (namespace tf_bot)
int PickFlashLanding( const FlashCand *c, int n, float flashRadius, bool throwerImmune = false );	// D11 (existing callers unchanged)
bool FlashUseful( bool targetImmune );					// D9

// server/tf_ghost_server.h  (namespace tf_ghost_server)
bool ImmuneToDamage( const CBasePlayer *pl, int bitsDamageType );	// D2
int GhostShieldCountNow( void );					// D5: GhostShieldCount( living Rebel bots, ShieldAllowed())

// server/bot/tf_bot.h  (class CTfBot)
void GiveGhostShieldKit( CBasePlayer *pl, const char *why );		// D6
struct Face { bool on; int ent; Vector pos; bool away = false; };	// D10 (existing struct gains `away`)
void SetFace( bool on, int ent, const Vector &pos, bool away = false );
// GhostRebel state gains: GhostShieldStyle style; GhostApproachStep step; bool flashDone; float flashAskAt;

// server/bot/tf_bot_manager.h  (namespace tf_bot_manager)
int GhostShieldCarriers( int *eligible = nullptr );			// D5: the living Rebel bots holding a shield (the live test reads it)
```

---

## 7. Tests to define

### 7.1 Pure self-tests (client DLL, test build)

`client/tf_ghost_selftest.cpp` (command `tf_ghost_selftest`), new functions registered in `GhostSelfTest_f`:
- `TestConcussionImmune`: living ghost + Concussion -> true; living ghost + Bullet / Melee / Explosion / Other -> false; not a ghost + Concussion -> false;
  an out-of-range kind -> false; the bits of the flashbang (`TF_DamageBitsFor( DamageKindFor( Flash ))`) map to Concussion and are immune, the frag's bits are not.
- `TestGhostShieldCount`: 0 -> 0, 1 -> 1, 2 -> 1, 3 -> 2, 4 -> 3, 5 -> 4, 10 -> 7, 32 -> 22; `shieldAllowed false` -> 0 for every n; negative -> 0; never above n.

`client/tf_bot_selftest.cpp` (the bot self-test command), new functions:
- `TestGhostShieldStyle`: no shield -> None for all three personalities; Rusher -> Back; Normal -> Front; Careful -> Front; the names; `TraitName` and
  `ZombieTraitName` agree for all three.
- `TestGhostApproach`: every branch of D8 in order: waiting -> Flash; flash in range -> Flash; flash out of range with Front -> ShieldFront, with Back and
  aware -> ShieldBack, with None -> Stalk; flash done + safe -> Charge; no flash + safe -> Charge; Front within 4 m -> Charge; Back not aware -> Stalk;
  NaN distance -> Stalk; exactly 12 m and exactly 4 m (the edges, inclusive).
- `TestFlashLandingImmune`: `PickFlashLanding` with a candidate 5 m from the bot's open eye and a teammate's open eye: refused when `throwerImmune` is false
  (today), picked when true; `enemyEyeClear false` or `reachable false` refused in both modes; the nearest to the enemy wins.
- `TestFlashUseful`: true / false.

### 7.2 Live checks (server DLL, test build)

- `server/tf_ghost_test.cpp`, `tf_test_ghost immune <client#>` (new stage): the player is a living ghost; a `TakeDamage( DMG_CONCUSSION )` of 15 leaves his
  health and armour unchanged and returns 0; a `DMG_BULLET` of 1 still hurts; a real flashbang (`tf_test_give`-free: a `CPlayerGrenade` spawned with the
  flashbang def, fuse 0.1 s) bursting 2 m in front of his eyes leaves `TF_LastFlashSent` for him unchanged while a Special Force player 2 m away, facing it,
  gets an afterimage >= `kMinStrength`; a ghost bot at the same spot is not blind (`SightNow != Blind`).
- `server/tf_ghost_test.cpp`, `tf_test_ghost botshield` (new stage): in a Ghost round on a de_ / cs_ map, `GhostShieldCarriers()` equals
  `GhostShieldCount( living Rebel bots, true )` right after the round start, each carrier holds the knife in hand and the shield in its Primary slot, and
  no Special Force bot carries one; on an as_ map the count is 0.
- `server/bot/tf_bot_ghost_rebel_test.cpp` (`tf_test_ghostrebel`), new arguments: `trait <rusher|normal|careful>` (sets the Rebel bot's personality),
  `shield <0|1>` (gives / removes its shield through `GiveGhostShieldKit`), and checks `check shieldfront` (during the approach the shield was the active
  item and the bot faced the dummy within 45 degrees), `check shieldback` (the knife was active, the shield on the back, and the bot's facing was more than
  135 degrees off the line to the dummy while it closed in), `check flash` (unchanged name; now it must pass with a single dummy facing the bot, no
  `pair`), `check flashfirst` (the `ghost-flash` line came before the `ghost-attack` / charge line), `check noblind` (the Rebel bot was inside its own burst
  and was never blind).

### 7.3 Existing tests that must change - CONFIRMED (human 2026-12-24: Approve all)

- `server/tf_ghost_test.cpp:122`, `tf_test_ghost` equip check for a **bot** Rebel: today "carries exactly 1 flashbang and **no shield**" (`c.shield == 0`).
  It must become "carries exactly `kGhostBotFlashbangs` flashbang, and a shield only when it is one of the round's drawn carriers (never on as_)". This
  reverses P15cf.6 decision 17 for bots, as the human's new request says ("70% ghost will carry shield").
- Not changed: `client/tf_ghost_selftest.cpp` `TestShieldBotsInGhost` (`ShieldBotsAllowed` stays the Special Force / general rule; the ghosts use D4 / D5),
  `TestFilterLoadout` and `TestGhostMayCarry` (unless Q3 changes the human rule), every P15cg.4 Special Force check.
- Evidence expectation that changes (not a code assertion): the P15cf.10 evidence stage "a dummy facing the Rebel bot -> `check nocharge`" no longer holds for
  a bot with a shield or a flashbang (it now approaches, flashes and charges); it still holds for a ghost bot with neither (`shield 0` and its flashbang
  used up).

---

## 8. Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` at 1600x900, `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`, `tf_mode ghost`)

1. **Root cause on cs_italy_cz, before the fix** (the current `tf-base-359` test build): a Ghost match with 5 + 5 bots, 3 rounds: the `TFBOT grenades`
   lines (flashbang=1 per Rebel bot), the `TFBOT grenade-stats` flash rejections (`flash-cand ... bot-sees`, `team`) and no `ghost-flash` line; the
   `TFGHOST bot-equip` absence of a shield. Quoted in the PR as the confirmed root cause.
2. **After the fix, cs_italy_cz**: the same match: `TFGHOST bot-shield ... count=4` (5 Rebel bots), `TFGHOST bot-equip` per bot with trait and style,
   `TFBOT ghost-approach` steps, `TFBOT ghost-flash` before every first charge, `TFFLASH immune` for ghosts in a burst; screenshots with
   `tf_dev_ghost_reveal 1`: an aggressive ghost closing in back first with the shield on its back, a neutral / defensive ghost closing in behind its
   raised shield, a ghost inside a flashbang burst with full health.
3. **A human ghost (the host on the Rebel side)**: a teammate's and a Special Force bot's flashbang burst in front of him: no white screen (screenshot), health
   unchanged (`TFGHOST immune` line); a Special Force bot beside the burst is blind (log).
4. **de_ map** (one with a `.pwf`): the 70 % count over 3 rounds, a ghost carrier planting the C4 with the shield on its back.
5. **as_ map**: `count=0 allowed=0`, no ghost bot with a shield, the flashbang approach still works.
6. **Waypoints win** (P15cb): the maps used have a `.pwf`; `TestNavSourcePriority` keeps passing.
7. **Single-player** smoke (a map, a flashbang thrown at the player's feet: he is flashed as today) and **a Default match** smoke (bots flash each other as
   today, the Special Force shield carriers of P15bb.6 unchanged).
8. **Real-build smoke run** (`scripts\smoke-map.bat`, quiet `engine.log`, no `Host_Error`) on cs_italy_cz in a Ghost match.
9. Self-tests: `tf_ghost_selftest`, the bot self-test, `tf_test_ghost immune`, `tf_test_ghost botshield`, `tf_test_ghostrebel` new checks, and the existing
   ones (`tf_test_ghost`, `tf_test_ghostmatch`, `TestShieldBotsInGhost`, `TestNavSourcePriority`) all pass.

---

## 9. Files to create / change (all in the fork `redplane/PrimeXT`, branch `tf/ghost-shield-flash-bots` from `tf-base-359`)

| File | Change |
|------|--------|
| `game_shared/tf_ghost_rules.h` / `.cpp` | D1 `ConcussionImmune`, D4 `kGhostShieldShare`, `GhostShieldCount` |
| `game_shared/bot/tf_bot_profile.h` / `.cpp` | D7 `TraitName` |
| `game_shared/bot/tf_bot_zombie.cpp` | `ZombieTraitName` forwards to `TraitName` (same strings) |
| `game_shared/bot/tf_bot_ghost.h` / `.cpp` | D7 style, D8 approach step and constants |
| `game_shared/bot/tf_bot_grenade.h` / `.cpp` | D11 `PickFlashLanding( ..., throwerImmune )`, D9 `FlashUseful` |
| `server/tf_ghost_server.h` / `.cpp` | D2 `ImmuneToDamage` (+ rate-limited log), D5 `GhostShieldCountNow` |
| `server/player.cpp` | D2: `ImmuneToDamage` first in `CBasePlayer::TakeDamage` |
| `server/tf_player_grenade.cpp` | D3: skip living ghosts in the `TF_FlashBlast` eye loop (+ log) |
| `server/bot/tf_bot_manager.h` / `.cpp` | D5: the ghost carrier draw at round start, the spawn rule, the pick-up rule, `GhostShieldCarriers`; remove the four "Rebel bot never a shield" gates (lines 219, 1132, 1196 and the `GiveBotKit` early return becomes the ghost branch) |
| `server/bot/tf_bot_loadout_run.cpp` | D6 `GiveGhostShieldKit` |
| `server/bot/tf_bot.h` / `tf_bot.cpp` / `tf_bot_brain.cpp` | D10 `Face.away`; the ghost state fields; the posture step skips ghost bots (`ShieldPostureStep` returns at once when `m_gr.on`, the ghost approach owns the shield) |
| `server/bot/tf_bot_shield_run.cpp` | the early return above |
| `server/bot/tf_bot_ghost_run.cpp` | D8 approach steps, D11 forced flash, flee lowers the shield |
| `server/bot/tf_bot_grenade_run.cpp` | D11 (no roll / cooldown for a forced GhostCharge, immune landing search, `impactSafe` skipped), D9 |
| `client/tf_ghost_selftest.cpp`, `client/tf_bot_selftest.cpp` | 7.1 |
| `server/tf_ghost_test.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp` | 7.2, and the 7.3 change after confirmation |
| `TACTICAL_FORCE.md` | the Ghost section: immunity, the 70 %, the shield styles, the forced flash |

In `hl` (branch `features/ghost-shield-flash-bots`): the `game/primext` gitlink bump to the new `tf-base-360` tag, this plan folder with
`implementation-plan.md` and `evidence/`. Approved by the human 2026-12-24 ("Approve all"; it edits the wiring blocks): one sentence in the CLAUDE.md /
agent wiring "Damage kinds and armour" item: "a living ghost takes no concussion damage and is never flashed (P15cj.1)".

No FGD, loadout catalogue, ballistics, VIP ban list, back-weapon or ground data change (no new weapon).

---

## 10. Done when

- The human has answered Q1 to Q9 and confirmed the 7.3 test change; the design is updated to the answers.
- `scripts\build-game.bat x64 test` and `scripts\build-game.bat` build clean (x64).
- Every self-test and live check in section 7 passes; the existing ghost, shield, bot and navigation self-tests keep passing.
- The evidence of section 8 is in `evidence/`, including the root-cause log from cs_italy_cz before the fix.
- The real-build smoke run is clean; single-player and a Default match are unchanged.
- Fork PR merged, `tf-base-360` tagged, `hl` PR bumps the gitlink; conventions met (no Valve content committed, CRLF kept in the plan files).
