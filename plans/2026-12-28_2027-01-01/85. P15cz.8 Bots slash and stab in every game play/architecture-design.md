# 85. P15cz.8 Bots slash and stab in every game play - architecture design

- **Task:** folder 85, P15cz.8, feature F66. Decision G20 and readings R9, R10, R11 (`gun-game-p15cz/goal.md`; approved by the human
  2027-01-01, reply "Approve", exactly as proposed there). **REPLACES** the 2026-12-09 rule (P15as.4) that a bot never stabs.
- **Depends on:** none. Independent of 77-84. Fork branch `tf/p15cz8-bot-stab` from the latest `tf-base-N`; hl branch
  `features/p15cz8-bot-stab`. Own worktree and own dist.
- **Relation to task 80 (Bots in Gun game):** 80's knife-stage rush ends in `MeleeFightStep`, whose buttons come from this task's rule
  (80 design D4.6). Whichever of 80 / 85 merges second shows a knife-stage bot's one-hit stab in its evidence; task 82 shows the combined
  result.
- **Status: BLOCKED - awaiting the human's confirmation of the existing test changes listed under "Existing tests that must change"**
  (AC7 asks for the list: two self-test / stage checks pin "a bot never stabs", the rule G20 replaces). Proposed default: **confirm**.
  Everything else is ready.
- **Author:** architect agent, 2027-01-01. Code read at PrimeXT `tf-base-481` (`0efa53e3`): `game_shared/bot/tf_bot_combat.{h,cpp}`
  (`MeleeFireInput`, `MeleeFireOutput`, `DecideMeleeFire`), `server/bot/tf_bot_brain.cpp` (`MeleeFightStep`), `server/bot/tf_bot_ghost_run.cpp`
  (the ghost's swing at a hostage), `server/bot/tf_bot_hostage_run.cpp` (the hunter's shot), `game_shared/weapons/tf_melee.{h,cpp}` (the
  stab: `Step`, `StabReachAt`, `StabProgressAt`, `BladeTimeFor`, `StabDamage`, `BotBonusDamage`), `game_shared/weapons/tf_melee_weapon.h`
  (`MeleeState`, `PhaseLeft`, `AttackLatched`), `game_shared/weapons/knife.h` (stab 80, reach 16 -> 48 u, progress 0.5 -> 1, wind-up 0.4 s),
  `server/tf_player_melee.cpp` (`ApplyMeleeDamage`, `Stab`: the damage order), `server/player.cpp` (`TakeDamage`: shield filter, armour,
  `(int)flDamage`), `server/tf_zombie_server.{h,cpp}` (`HandDef`: the nemesis x2; `OnMeleeHit`: the infection), `server/tf_ghost_server.cpp`
  (`KnifeMultiplierFor`), `server/tf_shield_server.cpp` (`MeleeOnShield`), `game_shared/tf_armour.h` (`Absorb`, melee 0.90),
  `client/tf_bot_selftest.cpp` (`TestBotMelee`), `server/tf_melee_test.cpp` (`botduel`, `botreport`).
- **Conventions followed:** a pure bot rule in `game_shared/bot` checked by `client/tf_bot_selftest.cpp`; the server glue as `CTfBot`
  members; `TFBOT` lines in both builds; stages and dev cvars only in the test build; no change to the melee weapon, its damage or the
  human's attacks (out of scope).

## Goal

A bot holding a melee weapon, in every game play, slashes as today and stabs instead when one stab would kill its current target, judged
with the target's real health and armour and every multiplier the server applies.

## How the stab works today (the facts the bot must respect)

- The stab is the secondary attack: hold `IN_ATTACK2` in Idle (cycle ready, not latched) -> `Windup` (stab_start, 0.4 s); still held at
  its end -> `Hold` (no time limit); release -> `Thrust` (stab_release: the blade's reach grows 16 -> 48 u, the damage progress 0.5 -> 1,
  damage `80 x progress` at the moment the blade first reaches the target: contact at 16 u 40, 32 u 60, 48 u 80). Released during the
  wind-up -> `Reverse` (a cancel, no damage, the latch set until `IN_ATTACK2` is released). `IN_ATTACK` is ignored outside Idle.
- Server damage order (`ApplyMeleeDamage`, `CBasePlayer::TakeDamage`): the stab damage with the attacker's hand Def (`HandDef`: the nemesis
  x 2) -> `BotBonusDamage` (a bot against a real player x 1.2, rounded) -> the ghost rear multiplier (x 1.5, `KnifeMultiplierFor`) -> the
  shield reduction (`MeleeOnShield`) -> a Classic zombie's hand on a living human infects instead of damaging (`OnMeleeHit`) -> armour
  (`tf_armour::Absorb`, melee: health takes 90 %, generic hit group) -> `(int)flDamage` is taken from health.

## The rule (D8.x)

| # | Decision |
|---|---|
| D8.1 | **One pure rule, two parts** (`game_shared/bot/tf_bot_melee.{h,cpp}`, new): `JudgeStab` (does one stab kill the target?) and `DecideMeleeButtons` (which buttons this frame). `DecideMeleeFire` (reach, cone, friend, freeze, aim, approach) is unchanged and feeds it. |
| D8.2 | **The one-hit judgement (R10):** predicted health damage = `Absorb( max( 0, round( BotBonus( stabDamage )) x rearMult - shieldReduction ), armour, generic, kind, Melee ).healthDamage`, where `stabDamage = PredictStabDamage( handDef, strikeDist )`; `kills` when `floor( healthDamage ) >= ceil( health )` (the server truncates the damage to an integer). `why`: `kills`; `too-healthy` (R11: slash); `infects` (R9: a Classic zombie's hand on a living human: slash as today); `shield` (the shield stops it all or the rest does not kill); `no-damage` (the target takes no damage: spawn protection, friendly fire off, dead). The inputs are read at the moment the bot decides, from the server (bots may know what a player cannot; the anti-wallhack rule exempts bots). |
| D8.3 | **The strike distance:** `StrikeDistance( reachDist, def )` = `reachDist` clamped to [`stabMinReach`, `stabReach`] (NaN -> `stabReach`). A target still closing from up to `kStabStartMarginU` beyond the reach is judged at the full reach (80), the distance the blade meets him at; one already close (20 u) is judged at 20 u (45), so a point-blank target is not over-estimated. |
| D8.4 | **When it starts a stab:** in Idle, with `stabKills`, the aim allowed (`canAim`), in the cone, no friend or protected hostage in line (`friendInLine` as today), not frozen, not latched, and `reachDist <= stabReach + kStabStartMarginU` (24 u: the wind-up is under way while the last step closes). Otherwise the slash exactly as today (`fire.attack` -> `IN_ATTACK`). Never both buttons. |
| D8.5 | **Finishing (AC5):** the judgement is made once, at the wind-up start; the bot then finishes the stab (it never cancels, which would cost a Reverse and the latch): `Windup` -> keep `IN_ATTACK2`; `Hold` -> release as soon as the target is in reach (`reachDist <= stabReach`) in the cone with no friend in line, or after `kStabHoldMaxS` 0.5 s in the Hold, or when the target is dead, gone or beyond `kStabGiveUpU` 160 u (a miss at worst: one stab cycle); a friend in line keeps the hold (no damage in the Hold) until the line clears, at most `3 x kStabHoldMaxS`, then it releases anyway (friendly fire then decides, as for a human). `Reverse`, `Thrust`: no button. The bot's movement, look and steering run every frame whatever the stab state (it never stops moving or turns its back because it stabs: the buttons are the only output of the rule). |
| D8.6 | **Which attacks (R9, AC4):** every melee attack a bot makes goes through `DecideMeleeButtons`: `MeleeFightStep` (every bot with a melee weapon in hand: the knife fight, zombies, nemeses, ghosts at a player, task 80's rush), the ghost's swing at a hostage (`tf_bot_ghost_run.cpp`), and any other place that presses the attack while a melee weapon is in hand (the developer greps the `ButtonsFor` / `kBtnAttack` presses of `server/bot`; today the hostage hunter's trigger `m_huntTrigger` is a gun shot, and gets the same glue only when its active item is a melee weapon). |
| D8.7 | **Per-bot stab state:** `CTfBot::m_stab { bool on; int target; float startedAt, holdSince; float predicted; }`, reset at spawn, death, a weapon switch and a target change while Idle. A target change during the wind-up or hold keeps the stab on the new target (the release rule of D8.5 uses the current target). |
| D8.8 | **Read-only server queries** used by the glue (no side effects, no log, no sound): `tf_shield_server::MeleeShieldQuery( victim, attacker, damage, MeleeStop &out )` (the geometry of `MeleeOnShield`, which now calls it and then plays the effects), `tf_zombie_server::WouldInfect( attacker, target )` (the predicate of `OnMeleeHit` without the infection), `tf_ghost_server::KnifeMultiplierFor` (already read-only), `tf_zombie_server::HandDef`. |
| D8.8b | **Targets:** a player (human or bot; the x 1.2 only against a real player) or an NPC (a hostage: 100 HP, no armour, no bonus, no rear multiplier). A target with `takedamage == DAMAGE_NO` is `no-damage`. |
| D8.9 | **Log (AC7, both builds):** `TFBOT stab slot=%d target=%d pred=%.1f hp=%.0f armour=%.0f mult=%.2f bonus=%d shield=%d dist=%.0f decision=stab|slash why=<why>` once per (bot, target) decision change and at every wind-up start; `TFBOT stab-step slot=%d target=%d step=windup|release|hold-timeout|give-up|friend-wait reach=%.0f` per stage change. The existing `TFBOT melee ... action=` line gains `attack2` (`action=stab` while a stab runs). `TFMELEE stab ... bot=1` (the weapon's own line) shows the damage dealt. |
| D8.10 | **Test build only:** `tf_dev_bot_stab` (1 default; 0 = the old slash-only bot, for A/B evidence and the `botduel` stage), `tf_dev_bot_stab_force` (1 = a bot stabs whenever a stab is allowed, whatever the judgement: used by the `predict` stage to compare the prediction with the dealt damage). |
| D8.11 | **Kept (AC6):** `DecideMeleeFire` and its approach (`approachUnaimed` of the zombie bots), the bots-fire-at-once rules, the trace budget (the rule does no trace: the reach, cone and friend tests are those `MeleeFightStep` already does), the ghost sneak and rear strike (the rear multiplier only makes a stab more likely from behind), the zombie and nemesis behaviour, the shield rules for melee (the shield sound and sparks still come from `ApplyMeleeDamage`: the stab goes through it like the slash). |

## Database changes

None.

## API changes

None (no HTTP API). Game-code interfaces (internal): `tf_bot_melee` (new); `tf_shield_server::MeleeShieldQuery`, `tf_zombie_server::WouldInfect`
(new, read-only); `MeleeOnShield` and `OnMeleeHit` keep their behaviour (they call the new queries).

## Environment variables

None. Test-build cvars: `tf_dev_bot_stab` (default 1), `tf_dev_bot_stab_force` (default 0).

## Contract

```cpp
// game_shared/bot/tf_bot_melee.h (new, pure: no engine calls; compiled into the server and the client self-test)
#include "tf_bot_combat.h"
#include "weapons/tf_melee.h"
#include "tf_loadout_choice.h"
namespace tf_bot_melee
{
constexpr float kStabStartMarginU = 24.0f;	// u: a stab may start this far beyond the stab reach (the 0.4 s wind-up covers the last step)
constexpr float kStabHoldMaxS = 0.5f;		// s in the Hold waiting for the target to come into reach, then the bot releases
constexpr float kStabGiveUpU = 160.0f;		// u: a target this far during the wind-up / hold: release at once
enum class StabWhy : unsigned char { Kills = 0, TooHealthy, Infects, Shield, NoDamage };
const char *StabWhyName( StabWhy w );		// "kills", "too-healthy", "infects", "shield", "no-damage"; "" out of range

float StrikeDistance( float reachDist, const tf_melee::Def &d );		// D8.3
int PredictStabDamage( const tf_melee::Def &d, float strikeDist, float fps );	// StabDamage( d, dist, StabProgressAt( d, BladeTimeFor( d, dist, fps ), fps ))
struct OneHitIn
{
	int stabDamage;				// PredictStabDamage with the attacker's HandDef (the nemesis x 2)
	bool botVsHuman;			// tf_melee::BotBonusDamage applies (a bot against a real player)
	float rearMult;				// tf_ghost_server::KnifeMultiplierFor (1 or 1.5)
	bool shieldCrossed; float shieldReduction;	// MeleeShieldQuery: the line crosses a shield, the points it removes
	float health, armour;
	tf_loadout_choice::ArmorKind armourKind;	// None with armour > 0 counts as Kevlar (as TakeDamage)
	bool infects;				// tf_zombie_server::WouldInfect
	bool takesDamage;			// alive, takedamage, not spawn-protected, friendly fire allows it
};
struct OneHitOut { bool stab; float healthDamage; StabWhy why; };
OneHitOut JudgeStab( const OneHitIn &in );				// D8.2; NaN health or damage -> no stab, TooHealthy

enum class Step : unsigned char { None = 0, Slash, Windup, Hold, Release, HoldTimeout, GiveUp, FriendWait, Busy };
const char *StepName( Step s );
struct ButtonsIn
{
	tf_bot::MeleeFireOutput fire;		// DecideMeleeFire's answer (attack = in reach, aimed, in the cone, no friend, not frozen)
	bool canAim, inCone, friendInLine, frozen;
	tf_melee::State state; bool attack2Latched;
	bool stabKills;				// JudgeStab( ... ).stab for the current target (ignored once a stab runs: D8.5)
	bool stabAllowed = true;		// tf_dev_bot_stab (test build), always true in the real game
	float reachDist, stabReach;
	float holdFor;				// s since the Hold began (0 outside it)
	bool targetGone;			// dead, removed, or no target
};
struct ButtonsOut { bool attack, attack2; Step step; };
ButtonsOut DecideMeleeButtons( const ButtonsIn &in );			// D8.4, D8.5; never attack and attack2 together
}

// server/bot/tf_bot.h (additions)
struct StabState { bool on = false; int target = -1; float startedAt = 0.0f, holdSince = -1.0f, predicted = 0.0f; };
StabState m_stab;
tf_bot_melee::OneHitOut JudgeStabFor( CBasePlayer *pl, CBaseEntity *target, float reachDist );	// gathers OneHitIn from the server (D8.8)
unsigned short MeleeButtons( CBasePlayer *pl, const tf_bot::MeleeFireInput &in, const tf_bot::MeleeFireOutput &fire, float now );	// D8.6 glue, logs D8.9

// server/tf_shield_server.h (addition)
bool MeleeShieldQuery( CBaseEntity *victim, CBasePlayer *attacker, float damage, MeleeStop &out );	// MeleeOnShield without HitEffects and Log
// server/tf_zombie_server.h (addition)
bool WouldInfect( const CBasePlayer *attacker, const CBaseEntity *target );	// the OnMeleeHit predicate, no infection
```

## Files to create / change

Fork (`redplane/PrimeXT`):
- New: `game_shared/bot/tf_bot_melee.{h,cpp}`, `server/bot/tf_bot_stab_test.cpp` (the `tf_test_botstab` stages).
- Changed: `game_shared/bot/tf_bot_combat.h` (the P15as.4 comment "A bot only slashes ... (human 2026-12-09)" replaced by the G20 rule and a
  pointer to `tf_bot_melee`); `server/bot/tf_bot.h` (`m_stab`, `JudgeStabFor`, `MeleeButtons`; the `MeleeFightStep` comment "(never stab)");
  `server/bot/tf_bot_brain.cpp` (`MeleeFightStep` uses `MeleeButtons`, comment; the stab state reset on spawn / death / switch);
  `server/bot/tf_bot_ghost_run.cpp` (the hostage swing uses `MeleeButtons`); `server/bot/tf_bot_hostage_run.cpp` (only if its trigger can
  fire a melee weapon, D8.6); `server/tf_shield_server.{h,cpp}` (`MeleeShieldQuery`, `MeleeOnShield` calls it); `server/tf_zombie_server.{h,cpp}`
  (`WouldInfect`, `OnMeleeHit` calls it); `server/CMakeLists.txt`, `client/CMakeLists.txt` (the new files); `client/tf_bot_selftest.cpp`;
  `server/tf_melee_test.cpp` (`botreport`, see below); `TACTICAL_FORCE.md` (the "Slash only (human 2026-12-09)" paragraph of the knife's
  bot section replaced by "Slash and stab (P15cz.8, human 2027-01-01)" with the rule, the logs and the test tools).
- hl: the gitlink only (CLAUDE.md and the wiring blocks are task 82's AC8).

## Tests to define

Client self-test `tf_bot_selftest` (`client/tf_bot_selftest.cpp`, new functions):
- `TestStabStrikeDistance`: below 16 -> 16, 30 -> 30, above 48 -> 48, NaN -> 48; `PredictStabDamage` at 16 / 24 / 32 / 40 / 48 u = 40 / 50 /
  60 / 70 / 80 with the knife row, and 160 at 48 u with a Def whose `stabMaxDamage` is doubled (the nemesis hand).
- `TestJudgeStab` (every branch): a bot against a human, no armour: 80 x 1.2 = 96 kills 96 HP, not 97 HP (the one-point case, both sides);
  bot against bot: 80 kills 80, not 81; Kevlar (100 armour): 96 x 0.9 = 86.4 -> kills 86, not 87; Kevlar + Helmet the same (generic group);
  low armour (2 points) runs out: the health share rises accordingly (`Absorb`); the ghost rear x 1.5: 144 x 0.9 = 129.6 kills a 100 HP
  Kevlar man; from the front (x 1.0) not; the nemesis (160 x 1.2 x 0.9 = 172.8) kills 100 HP + Kevlar; a Classic infecting hit -> `infects`,
  no stab, even with 1 HP; a shield crossed: a reduction that stops it all -> `shield`, a partial one counted (the rest compared to health);
  `takesDamage` false -> `no-damage`; a hostage (100 HP, no armour, no bonus) -> too-healthy at full health, kills at 80; NaN health -> no stab.
- `TestDecideMeleeButtons`: Idle + stabKills in reach -> attack2 (`Windup`), never attack; Idle + stabKills 20 u beyond reach, in the cone ->
  attack2; 30 u beyond -> the slash rule (approach, no button); Idle, no stabKills, `fire.attack` -> attack only (the slash, AC3); latched ->
  slash rule; `stabAllowed` false -> slash rule whatever `stabKills`; friend in line or out of the cone -> no stab start; frozen -> nothing;
  Windup -> attack2 held (also when the target left reach: no cancel); Hold + in reach -> release (both false, `Release`); Hold out of reach
  0.2 s -> hold; 0.5 s -> `HoldTimeout` release; target gone -> release; beyond 160 u -> `GiveUp` release; Hold + friend in line -> hold
  (`FriendWait`) until 1.5 s, then release; Reverse / Thrust -> no button (`Busy`); never attack and attack2 together over every input of
  a small grid.

Server stages `tf_test_botstab <stage>` (new, test build, a listen server with bots; each logs `TFBOTSTABTEST <stage> <check> PASS|FAIL`):
- `predict`: with `tf_dev_bot_stab_force 1`, a knife-only bot stabs the host placed at 40 u and 48 u, without armour and with Kevlar, and a
  bot target: the `TFBOT stab pred=` health damage equals the health the target lost (`TFMELEE stab ... hp=a->b`), within 1 point.
- `weak` (Default or Team Deathmatch): the host at 50 HP, no armour; a knife-only bot fights him -> `TFBOT stab decision=stab why=kills`, the
  host dies by a stab (`TFMELEE stab ... bot=1 hp=50->0` or below).
- `healthy`: the host at 100 HP with Kevlar -> `decision=slash why=too-healthy` and the first attack is a slash (AC3).
- `ghost` (Ghost match): a ghost bot reaching a Special Force host (100 HP, Kevlar) from behind -> `decision=stab why=kills mult=1.50`; a
  frontal approach -> `why=too-healthy`, slash.
- `nemesis` (Zombie match, Nemesis round): the nemesis bot on the host (100 HP, Kevlar) -> `decision=stab why=kills`.
- `infect` (Zombie match, Classic round): a zombie bot on the host at 10 HP -> `why=infects`, a slash, the host infected (no stab).
- `shield`: the host holding the ballistic shield facing the bot -> no stab counted through it (`why=shield` or `too-healthy`, `shield=1`).
- `nofreeze` (AC5): a stab started, then the host moved 200 u away during the wind-up -> `stab-step ... give-up` within the wind-up + 0.1 s,
  the bot's distance to the host shrinks in the next 2 s (it kept moving), no frame with the bot standing for longer than the stab's own
  length (`TFBOT melee ... action=approach` lines).

Existing tests that must change (**BLOCKED until the human confirms**):
- `client/tf_bot_selftest.cpp` `TestBotMelee` (lines 914-915): the comment "There is no attack2 member: a bot never stabs (human
  2026-12-09)" and the `static_assert( sizeof( MeleeFireOutput ) == 2 * sizeof( bool ), "... no secondary attack" )` pin the rule G20
  replaces. `MeleeFireOutput` itself does not change (the stab is decided by `DecideMeleeButtons`), so the assert would still compile, but its
  message states a rule that is no longer true: the comment becomes "P15cz.8 (G20): DecideMeleeFire decides reach and approach; the slash or
  stab is tf_bot_melee::DecideMeleeButtons" and the assert's message "MeleeFireOutput holds attack and approach only: the buttons are
  DecideMeleeButtons'". Every `DecideMeleeFire` check stays.
- `server/tf_melee_test.cpp` `botreport` (lines 888-924): the pass condition `stabs == 0` ("a never stabbed") becomes "no flesh stab by a on b
  that left b alive" (a bot stabs only to kill in one hit, G20); the slash counts, the damage per slash and the cycle gaps are unchanged. The
  stage comment changes accordingly. (`botduel` keeps 400 HP, so a correct bot slashes until b is weak enough.)
Why: G20 (human 2027-01-01) replaces "a bot never stabs" in every game play; these two checks are the only ones that pin it (searched:
`never stab`, `attack2=0`, `StabRecord` users at `tf-base-481`). The ghost, shield and melee stages that drive a stab themselves are unchanged.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; one short run per case)

1. `tf_bot_selftest` 0 failed; `tf_test_botstab` every stage PASS; `tf_test_melee` `botduel` / `botreport` PASS.
2. Default or Team Deathmatch with bots: a bot's one-hit stab on a weakened human (`TFBOT stab decision=stab why=kills`, `TFMELEE stab ...
   bot=1`, screenshot of the stab), and a bot slashing a healthy human (`why=too-healthy`).
3. Ghost match: a ghost bot's stab from behind (`mult=1.50`).
4. Zombie match, Nemesis round: a nemesis bot's stab; a Classic round: `why=infects` with a slash.
5. If task 80 is merged: a Gun game knife-stage bot stabbing for a one-hit kill (else task 80 or 82 shows it).
6. AC6: `TFBOTREACT` and `TFBOT trace-budget` lines unchanged in the same runs; a knife hit on a shield still logs `TFSHIELD fx`.
7. Real-build smoke (`scripts\smoke-map.bat`, logcheck clean).

## Done when

The human has confirmed the listed test changes; the self-tests and stages pass; the evidence shows each item; the x64 real and test builds
succeed; the fork PR is merged and tagged `tf-base-N+1`; the hl PR bumps the gitlink.
