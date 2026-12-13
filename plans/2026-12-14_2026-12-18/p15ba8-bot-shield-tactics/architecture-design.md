# P15ba.8: bots use the ballistic shield as cover and fight shield holders sensibly: architecture design (revised after the human's answers)

- **Task:** `p15ba8-bot-shield-tactics/`. Feature **F15ba.8** (human, 2026-12-13).
- **Split (2026-12-13, after the answers to OQ-8.3 and OQ-8.5):** the scope that the answers added is in two tasks of their own, built first:
  **P15ba.9** `p15ba9-bot-blindness/` (bots are blinded by flashbangs; the `Retreat` task and the facing override) and **P15ba.10**
  `p15ba10-bot-grenades/` (bots carry M61s and flashbangs and throw them to flank and push; `ThrowGrenade`, the aim helpers). **Build order:
  P15ba.9 -> P15ba.10 -> P15ba.8** (the numbers follow the order the tasks were raised, not the build order).
- **Depends on:** P15ba.9, P15ba.10, P15ba.6 (bot VIP role), P15ba.3 (VIP kit), P15ba.4 (as_ ban), P15az.5 / P15az.6 / P15az.13 (shield, protection
  box, blast rules), P15o phases A to D, P14b.
- **Branches:** fork `tf/p15ba8-bot-shield-tactics` from the latest `tf-base-N` (after P15ba.10's tag); hl `features/p15ba8-bot-shield-tactics`.
- **Status: READY** once P15ba.9 and P15ba.10 are merged. The human's answers (2026-12-13, in `description.txt`): OQ-8.1 yes (the bot VIP uses the
  shield; the `botvip` test change in 7.3 is **confirmed**), OQ-8.2 approved, OQ-8.3 changed (-> P15ba.10), OQ-8.4 approved (convention line, 4),
  OQ-8.5 changed (-> P15ba.9; the flashbang now counts against a bot holder), OQ-8.6 approved (no other bot gets a shield). No open questions.
- **Author:** architect agent, 2026-12-13. No production code.

## 0. What the code does today (facts the design rests on)

### 0.1 What the shield covers

No hit-group or angle rule exists. The protected area is **one oriented box**: the hitbox of the p_ model's `shield` bone, 31 x 7.9 x 62 u
(mins (-15.5, -7.8, -53.2), maxs (15.5, 0, 9)), posed every shot where the client draws it (`tf_shield_server::BoxFor`, `PosePlayer`):
- **In hand** (the shield is the active weapon): on `Bip01 L Hand` of the `shielded` hold, about 20 u in front of the holder, centred on him;
  it follows his yaw, view pitch, stance and gait. Standing (hull 72 u) the 62 u panel leaves part of the head top and the lower legs open;
  crouched (36 u) it covers nearly the whole front. From the side and from behind it covers nothing.
- **On the back** (another weapon in hand): on the Bomb anchor (with the per-model correction), so the front, sides, head and legs are open.
- A **bullet** stops at the first box its path crosses before the engine's hit point; the falloff damage loses 80 (`tf_shield::ReduceDamage`), the
  rest goes to the holder x1. A path that misses the box hits the body hitbox normally. The CS player-model shield hitbox (group 8) is off.
- **Melee / blast**: the line attacker eye (melee) or explosion + 1 z (blast) -> holder origin is tested against the box: crossing -> minus 80.
- **Flashbang**: its eye path ignores players and shields (only walls block the eyes): a holder is blinded like anyone; since P15ba.9 bots too.

### 0.2 Which of today's weapons hurt a holder through the held shield

| Weapon / item | Rule | Through the held shield |
|---|---|---|
| **AWP** (115, range modifier 0.99) | 115 x 0.99^(d/500) - 80 | **yes: 35 at 0 u, 33 at 500 u, 31 at 1500 u, 17 at its 8192 u limit.** The only gun. |
| Dragunov (80), Scout (75), AR-10 (70) | <= 80 -> 0 | no, at any distance |
| Desert Eagle, Colt Python (54), every rifle, SMG and pistol (20 to 36), M3 / XM1014 pellets (15 / 12, each on its own) | <= 80 -> 0 | no |
| **M61** (150 linear to 0 at 315 u) | crossing the box -> damage - 80, else full | **yes**: landed beside or behind him, full (131 at 40 u); in front, 51 at 40 u |
| **Flashbang** | blinding ignores the shield | **yes, against humans and (P15ba.9) bots**: blinds him whatever his shield; its 15 damage is cut to 0 in front |
| Knife (slash 35; 49 for a bot against a human) | melee line eye -> origin | only when that line misses the box |

TF models no penetration; "penetrates the shield" means **residual damage above 0 after the 80 reduction**, computed from the bullet table (D4),
so a future weapon is classified automatically. **No sniper rifle but the AWP works.** On as_ maps the M61 and every sniper rifle are banned for
everyone but the VIP (P15ba.4), so a Rebel there has his guns, the knife and (P15ba.10) flashbangs.

### 0.3 Who can be a holder, how bots look and move

Humans (loadout Primary, armoury item 19) anywhere except as_ maps, where only the VIP has one; among bots only the bot VIP (OQ-8.6). `StepWalk` /
`WalkTo` already separate view and walk (`MoveFromDirection`), and P15ba.9 adds `m_face` (`FacedLookYaw`): the view stays on a threat while the
path drives the walk.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Who raises the shield (AC1) | **Any bot that carries a shield** (today the bot VIP, OQ-8.1) raises it (selects it by class name) while it **moves or holds a position** (`MoveToPosition`, `HuntEnemy`, `SeekCover`, `Retreat`, `Camp`, roaming) and lowers it (selects its best gun: the VIP's Desert Eagle) to **fight** (`FightEnemy` current), to break an obstacle (`DestroyBreakable`) or to throw (`ThrowGrenade`). Pure `DecideShieldPosture`, a 2 s hold between switches (draw + holster take about 1.8 s), broken by an enemy Seen within `kShieldLowerNowDist` 400 u. The P15ba.6 VIP desires already decide fight versus run on (fights within 800 u or when hit, runs on after a 5 s duel), so he runs with the shield up and lowers it to duel. `WeaponUsable( kClassShield )` stays false (the gun rating never picks the shield), so `TestBotShieldNeverUsable` is unchanged. | The human: "when bot holds it, if it is pushing to a position, it should utilise the shield as cover"; OQ-8.1 "Bot can use shield". A shield in hand cannot shoot (no one-hand gun, OQ-3.1), so it is lowered to fight. |
| D2 | Facing while it advances | While the shield is raised, `m_face` (P15ba.9) is on with the **threat**: (1) the fight target if Seen; (2) else the nearest enemy in memory within `kShieldThreatRange` 2500 u (any source, `Server` included: bots may know hidden positions, human 2026-12-03); (3) else off (the view follows the walk). Ladder / swim links keep the normal look (P15ba.9 rule). | AC1: "turned toward the known or likeliest threat while it advances". Facing straight on puts the centred box between them. |
| D3 | What is "damageable and visible" (AC2) | Perception computes for each Seen enemy carrying a shield (`BoxFor` true) a **`ShieldView`**: carry, box centre, and per body part a sample point: the holder's model hitboxes posed by the shield's own `PosePlayer` (new `tf_shield_server::BodySamples`: head, chest, stomach, both upper arms, both thighs, both calves; group 8 skipped). A part is **damageable and visible** when the trace bot eye -> sample (`dont_ignore_monsters`) ends on the holder with a body hit group (not blocked by a wall or another player; glass is fine) **and** `tf_shield::SegmentHitsBox( box, eye, hit point )` is false. Also `meleeOpen` (eye -> origin misses the box). 5 Hz per (bot, holder), at most 2 Seen holders per bot, inside the trace budget; the box test (pure math) runs before the world trace. A holder with no box (dead, `box=none`) -> no `ShieldView`, the fight is today's. | The exact rule the bullet and melee code apply; a human in the bot's seat sees the shield and what it leaves open. |
| D4 | Which weapons work (AC3) | `tf_bot::ThroughShieldDamage( weaponId, dist, reduction )` = `ReduceDamage( DamageAtDistance( bullet def, dist ), reduction )` per bullet or pellet, with the new pure map **`tf_ballistics::BulletForWeapon( weaponId, &bulletType, &pellets )`** (every gun: the literal its .cpp passes to `FireBullets`); a self-test pins the set of guns with a value > 0 at 0 u to exactly `{ weapon_awp }`. M61: always works (D7 lands it on the side away from the box). Flashbang: works on every holder (humans and, P15ba.9, bots). Knife: only when `meleeOpen`. | AC3: "uses only what truly works", from the tables the damage code uses. |
| D5 | The attacker's choice (AC2 to AC4) | Pure `tf_bot::DecideVsShield`, at the 10 Hz brain tick for the fight target when it has a `ShieldView`, first match wins: **1 AimExposed**: a damageable part is visible (or `meleeOpen` with the knife in hand) -> aim at it (D6), fire with the normal fire rule. **2 ShootThrough**: a carried gun with ammo has `ThroughShieldDamage > 0` at the distance -> switch to the one with the most, aim at the box centre, fire. **3 ThrowFrag**: carries an M61 and P15ba.10's frag safety holds for the D7 landing (bot and teammates outside 315 + 32 u, reachable, cooldowns) -> `PlanThrow( Frag, landing, holder, Opportunity::Shield )`. **4 ThrowFlash**: carries a flashbang and P15ba.10's flash landing rule holds for a point near the holder (his eye clear to it, the bot's and teammates' eyes blocked or beyond 590 u) -> `PlanThrow( Flash, ... )`; then during the holder's blind window (`strength x 5 s`, at least 1.5 s; the bot reads it from the flash result it caused) it **flanks**: walks to the node within 600 u most to his side (`PickFlankNode`), facing him, and fires when a part shows. **5 CloseIn**: rule 3 or 4 fails only on reach and the holder's shield is in hand (he cannot shoot) -> walk toward him facing him until in reach. **6 FallBack**: anything else (nothing it carries hurts him, no part shows, or the M61 is too close to throw) -> `BeginRetreat( holder, why=shield )` (P15ba.9's `Retreat`, D8), **except against the VIP** (D11). Rule 6 starts after 2 consecutive ticks (0.2 s) with nothing better; rules 1 to 5 end it at once. A target **without** a shield: `None`, today's fight. | The human's order: attack a visible damageable part; else a sniper rifle, grenade or flashbang that can damage him; otherwise fall back. |
| D6 | Which part to aim at | `PickExposedPart( mask, headRoll )`: the existing per-difficulty headshot roll (`m_headAim`, every 0.7 s) picks the head when it is exposed; else the first exposed of chest, stomach, upper arms, thighs, calves, head. The aim point is the part's sample point (not `te->pos` + 18); the bot's aim error and the weapon's cone apply as today (a shot may still hit the shield, as a human's would). | AC2. |
| D7 | Where the M61 lands | Pure `GrenadeLandingPoint( holderFeet, holderOrigin, boxCentre )`: 40 u (`kLandBehind`) from his feet in the horizontal direction **from the box centre through him** (behind him with the shield in hand, in front with it on his back), so the blast -> origin line misses the box (131 instead of 51). The flashbang lands where P15ba.10's flash rule finds a point (his feet when the bot is behind cover from it). | Full damage instead of the reduced one; one throw implementation (P15ba.10). |
| D8 | Falling back without turning its back (AC4) | P15ba.9's `Retreat` task (desire 96) with `why=shield`: the safe node is `PickRetreatNode` (out of the holder's line of fire, away from him, no ladder, within 900 u) and `m_face` stays on the holder for the whole retreat and at the node, so the bot backs or side-steps and never turns its back. It **ends** when `DecideVsShield` gives rule 1 to 5 (a part shows, he turned away, he lowered the shield, a weapon now works, the M61 is now far enough), when he has not been Seen for `kFallBackForget` 6 s (mission / hunt resume), or after `kFallBackMax` 15 s. No blind fire here (that is the blinded case, P15ba.9). | AC4: "falls back to a safe point ... while facing the shield holder: it never turns its back; re-engages when a damageable part becomes visible or the holder turns away". |
| D9 | A blinded holder | When the holder is a bot that a flash blinded (P15ba.9), it retreats facing the threat with its shield still in hand (the posture rule raises it during `Retreat`). | Consistent with D1 and P15ba.9. |
| D11 | The VIP never makes a bot fall back (human, 2026-12-13: "For as_ map, even face the shield, bot will try to attack if the shield holder is VIP") | When the holder is the VIP of a VIP round (`ITfGameMode::VipIndex() == holder`; `ShieldFightIn::holderIsVip`), rules 1 to 5 are unchanged (exposed parts first, then any weapon or grenade that works; CloseIn applies whether his shield is in hand or on his back) and rule 6 becomes **7 Press** instead of FallBack: the bot keeps attacking. It walks to the node within 600 u most to his side or behind him (`PickFlankNode`, the same scoring as the flash flank; none -> straight toward him along the graph), facing him (`m_face`), and keeps firing at him while it moves (at an exposed part when one shows, else at the box centre: the shot may be stopped, but it presses him); within 150 u with the knife in hand it slashes at his side. Press never starts `Retreat`; a bot that was already retreating from someone else is not affected. Fallback (rule 6) applies only to a holder who is not the VIP (any other map, or a non-VIP on an as_ map, which the ban makes impossible today). A blinded bot (P15ba.9) still retreats: it cannot see him. | The human's change of 2026-12-13: killing the VIP is the Rebels' whole objective. |
| D10 | Bots and SP / MP | Bots are multiplayer only; the shield protection, grenade and bullet code this task reads are shared and unchanged; single-player gets a smoke run only. | Bots-MP-only decision (2026-12-03). |

## 2. Database / API / network / environment

None. Test build only: the command `tf_test_botshield` (7.2).

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_shield.{h,cpp}` (new, pure, both DLLs, no engine calls)

```cpp
namespace tf_bot
{
constexpr float kShieldThreatRange = 2500.0f, kShieldPostureHold = 2.0f, kShieldLowerNowDist = 400.0f;
constexpr float kLandBehind = 40.0f, kFlankRadius = 600.0f, kFallBackForget = 6.0f, kFallBackMax = 15.0f;
constexpr int kFallBackStartTicks = 2;

enum class BodyPart : unsigned char { Head = 0, Chest, Stomach, LeftArm, RightArm, LeftLeg, RightLeg, Count };
bool PartOfHitgroup( int hitgroup, BodyPart &out );	// 1..7 -> the part; 0, 8 and others -> false
const char *PartName( BodyPart p );			// "head" "chest" "stomach" "left-arm" "right-arm" "left-leg" "right-leg"
int PickExposedPart( unsigned mask, bool headRoll );	// D6; -1 when the mask is empty
int ThroughShieldDamage( int weaponId, float dist, int reduction );	// D4; 0 for no bullet row, NaN distance, reduction >= damage

enum class ShieldCarry : unsigned char { None = 0, InHand, OnBack };	// mirrors tf_shield::Carry (static_assert in the server)
enum class ShieldTactic : unsigned char { None = 0, AimExposed, ShootThrough, ThrowFrag, ThrowFlash, CloseIn, FallBack, Press, Count };
const char *TacticName( ShieldTactic t );	// "none" "aim-exposed" "shoot-through" "throw-frag" "throw-flash" "close-in" "fallback" "press"
struct ShieldFightIn
{
	ShieldCarry carry;
	bool holderIsVip;		// D11: the holder is the VIP of a VIP round -> Press instead of FallBack, CloseIn whatever his carry
	unsigned exposedMask;
	bool meleeOpen, meleeInHand, headRoll;
	float dist;
	int throughWeaponId;		// the carried gun with ammo and the highest ThroughShieldDamage > 0 at dist; 0 = none
	bool fragReady, fragTooClose;	// P15ba.10 frag rule for the D7 landing; tooClose = only the bot's own distance fails
	bool flashReady;		// P15ba.10 flash landing found, cooldowns over
	bool grenadeTooFar;		// a carried grenade fails only on reach
	bool flankWindow;		// our flash blinded him and the window runs
	int ticksNothing;		// consecutive ticks with only FallBack possible (kept by the caller)
};
struct ShieldFightOut { ShieldTactic tactic; int part; int switchToWeaponId; bool flank; };
ShieldFightOut DecideVsShield( const ShieldFightIn &in );

enum class Posture : unsigned char { Keep = 0, Raise, Lower };
struct PostureIn { bool carriesShield, shieldActive; TaskId task; bool gunUsable; float sinceSwitch; float seenEnemyDist; bool inReload; };	// seenEnemyDist < 0: none
Posture DecideShieldPosture( const PostureIn &in );

struct FlankCand { float dist; float offFacingDeg; bool ladderOnPath; bool reachable; };
int PickFlankNode( const FlankCand *c, int n );	// nearest to 90 degrees off his facing, reachable, no ladder, within kFlankRadius; -1 none
Vec3 GrenadeLandingPoint( const Vec3 &holderFeet, const Vec3 &holderOrigin, const Vec3 &boxCentre );	// D7
}
```

### 3.2 `game_shared/weapons/tf_ballistics.{h,cpp}` (addition)

```cpp
// P15ba.8: the bullet type a gun passes to FireBullets and its pellets per shot; false for a weapon that fires no bullet (knife, grenade, C4, shield, tools)
bool BulletForWeapon( int weaponId, int &bulletType, int &pellets );
```

### 3.3 Server

- `server/tf_shield_server.{h,cpp}`: `struct BodySample { int hitgroup; Vector point; }; int BodySamples( CBasePlayer *pl, BodySample *out, int max );`
  (hitbox centres posed by `PosePlayer`, group 8 skipped, 0 when the model cannot be posed).
- `server/bot/tf_bot.h`: `Percept` gains `struct ShieldView { int ent; tf_bot::ShieldCarry carry; Vector boxCentre; unsigned exposedMask;
  Vector partPoint[7]; bool meleeOpen; float facingYaw; float at; } shield[2]; int shieldCount;`; `CTfBot` gains the tactic state
  (`m_shieldTactic`, `m_ticksNothing`, `m_flankUntil`, `m_postureAt`) and `void ShieldPostureStep( CBasePlayer *, float now );`,
  `void VsShieldStep( CBasePlayer *, float now );`, `void FlankStep( CBasePlayer *, float dt );`.
- `server/bot/tf_bot_perception.cpp`: fills `ShieldView` (D3).
- `server/bot/tf_bot_brain.cpp`: `BrainDecide` calls `VsShieldStep` after the target pick and `ShieldPostureStep` before `WeaponStep`; `WeaponStep`
  does nothing while the posture says Raise; `FightStep` aims at `partPoint[part]` (AimExposed) or the box centre (ShootThrough), holds fire for
  any other tactic, never fires with the shield in hand, and runs `FlankStep` / CloseIn walking (`WalkTo` with `m_face` on the holder).
- `server/bot/tf_bot_shield_run.cpp` (new): `VsShieldStep`, `ShieldPostureStep`, `FlankStep`, the candidate traces, the logs.
- `server/bot/tf_bot_shield_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botshield`.
- `server/tf_vip_test.cpp`: the `botvip` stage (7.3).

### 3.4 Logs (both builds)

`TFBOT vsshield slot=<n> target=<n> carry=<hand|back> exposed=<parts|none> tactic=<name> part=<name|-> weapon=<class> dist=<u>` (on change, at most
1/s per bot); `TFBOT shield-posture slot=<n> raise|lower task=<name> why=<task|near|hold>`; `TFBOT shield-face slot=<n> threat=<ent|path> err=<deg>`
every 3 s while raised (`at_aiconsole`); P15ba.9's `retreat ... why=shield` / `retreat end` and P15ba.10's `throw-plan ... why=shield` lines.

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_shield.{h,cpp}` (new) | 3.1 |
| fork | `game_shared/weapons/tf_ballistics.{h,cpp}` | 3.2 |
| fork | `server/tf_shield_server.{h,cpp}` | `BodySamples` |
| fork | `server/bot/tf_bot.h`, `tf_bot_brain.cpp`, `tf_bot_perception.cpp`, `tf_bot_shield_run.cpp` (new), `tf_bot_shield_test.cpp` (new) | 3.3 |
| fork | `server/tf_vip_test.cpp` | 7.3 |
| fork | `server/CMakeLists.txt`, `client/CMakeLists.txt`, `client/tf_bot_selftest.cpp` | new files, 7.1 |
| fork | `TACTICAL_FORCE.md` | "Bots and the shield (P15ba.8)" (0.2's table, D1 to D9); the P15ba.6 bullet "He never selects the shield" rewritten (OQ-8.1) |
| hl | `CLAUDE.md` + the three agent wiring blocks (kept identical) | OQ-8.4 (approved): add "**New gun -> add its bullet row (P15ba.8):** every new gun adds its row to `tf_ballistics::BulletForWeapon` (`game_shared/weapons/tf_ballistics.cpp`: weapon id, the bullet type its .cpp passes to `FireBullets`, pellets); `TestBulletForWeaponCoversGuns` fails without it. The bots use it to know which weapons hurt a shield holder." |
| hl | plan folder | implementation plan, evidence |

## 5. Edge cases

- Two holders in view: `ShieldView` for the two nearest; the tactic is for the target.
- The holder switches to his gun: the box moves to his back; the front parts show -> AimExposed (a fallback ends).
- Crouched holder facing the bot: usually nothing exposed -> AWP / grenades / fallback.
- A wall hides the open part: not exposed. A teammate in the line: the existing `FriendInLine` hold-fire.
- No waypoints: fallback backs straight away (P15ba.9), CloseIn and flank are skipped; never a crash.
- Round freeze: the posture may raise; no fire, no throw.
- as_ maps: Rebels have no AWP or M61, so against the VIP they aim at exposed parts, flash him (P15ba.10) and flank, or press him (D11): they never fall back from him.

## 6. Risks

Balance on as_oilrig: Rebel bots press the VIP and never fall back from him (D11), firing into his shield while they flank; he is slower with it in hand
(8 kg: 117.5 instead of 147.5 u/s), and Rebel flashbangs now blind him. The evidence logs the round results; tuning would be a follow-up.

## 7. Tests

### 7.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotShieldParts`: `PartOfHitgroup` 0..9 (0 and 8 false); `PartName`; `PickExposedPart` (empty -> -1; head only -> head either roll; head + chest ->
  head with the roll, chest without; legs only -> a leg; the full order).
- `TestBotShieldThroughWeapons`: AWP at 0 / 500 / 1500 / 8192 u = 35 / 33 / 31 / 17, 0 beyond its range; the set of registry guns > 0 at 0 u is exactly
  `{ weapon_awp }`; knife, grenades, C4, shield -> 0; reduction 0 -> full damage; NaN distance -> 0.
- `TestBulletForWeaponCoversGuns`: every registry gun row has a `BulletForWeapon` row whose bullet type has a `GetBulletDef`; no non-gun row has one;
  pellets 1 except the M3 and the XM1014.
- `TestBotShieldTactic`: every branch of `DecideVsShield` (carry None; exposed wins over everything; knife with / without `meleeOpen`; ShootThrough with its
  id; frag ready; flash ready; flank window; `fragTooClose` -> FallBack; `grenadeTooFar` in hand -> CloseIn, on the back -> FallBack; the first tick of
  nothing -> no FallBack, the second -> FallBack). D11 with `holderIsVip`: the same inputs that give FallBack give **Press** (never FallBack, also
  on the second tick and with `fragTooClose`); `grenadeTooFar` with his shield on the back -> CloseIn; exposed / ShootThrough / throws unchanged
  (rules 1 to 5 win over Press); `TacticName( Press )` = "press".
- `TestBotShieldPosture`: no shield -> Keep; Move / Hunt / SeekCover / Retreat / Camp / Normal -> Raise; FightEnemy with a gun -> Lower, without -> Keep;
  DestroyBreakable / ThrowGrenade -> Lower; the 2 s hold -> Keep unless an enemy is Seen within 400 u; already in state -> Keep; in reload -> Keep.
- `TestBotShieldFlank`, `TestBotShieldLanding`: `PickFlankNode` (nearest to 90 degrees, ladder / unreachable / too far rejected); `GrenadeLandingPoint` with
  the box in front (40 u behind him) and on the back (40 u in front).
- `TestBotShieldNeverUsable` (existing): unchanged and passing.

### 7.2 `tf_test_botshield <bot#> <stage> [args]` (server, test build; `TFBOTSHIELDTEST stage=<s> ... ok|FAIL`)

`setup <holder#> <dist> <front|side|back> [crouch]` (places and pauses the bot; the holder facing it, 90 degrees off, or away); `view` (the bot's
`ShieldView` and, as a control, the parts with the boxes ignored via `g_forceNoBox`: ok when every exposed part is also exposed in the control and, front
standing, at least the chest is covered); `tactic <expected>`; `shoot <s>` (ok when the bot fired, at least half of its hits are on the holder's body, the
holder lost health); `frag` (gives an M61: ok when the holder took more than 80 from the blast with no `TFSHIELD hit kind=blast` and nobody else was hurt);
`flash` (gives a flashbang: ok when the holder's `TFFLASH send` (human) or `TFBOT flashed` (bot) has img > 0.5, the thrower was not blinded, and the
bot flanked and fired); `awp` (gives the AWP: `shoot-through` and a `TFSHIELD hit ... before>=97 after>=17` from the bot); `retreat <s>` (rifle only, holder
front: `retreat why=shield` started, the max view-to-holder angle <= 90 after 1 s, the end node out of his line or `why=no-cover`); `reengage` (during
`retreat` the holder turns away: `retreat end` within 1 s and the bot fires); `press <s>` (the holder is the VIP, rifle only, holder front, crouched:
tactic `press`, no `retreat` line in the time, the bot fired at him and ended nearer his side or back than it started: the angle off his facing grew,
or it reached 150 u); `advance <threat#>` (the bot is the VIP: for 10 s of walking the shield is
active for at least 80 % of the samples and the view-to-threat angle <= 30 degrees for 80 % of them after the first second).

### 7.3 Existing tests that must change (confirmed by the human, OQ-8.1, 2026-12-13)

- **`tf_test_vip botvip`** (`server/tf_vip_test.cpp`, P15ba.6) reports FAIL today when the bot VIP holds the shield. New check: FAIL when he holds it
  while `FightEnemy` is his current task with a usable gun after the posture hold ran out, or never raises it during 20 s of walking; the line adds
  `posture=<raise|lower>`.
- No self-test changes.

### 7.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture, `+maxplayers 8`)

1. Self-tests green (7.1, and P15ba.9 / P15ba.10 still green).
2. **MP as_oilrig, bot VIP advancing behind the shield** (`tf_test_vip pick <bot#>`): `advance` ok; screenshots from the Rebel side (in front, behind-right)
   of the VIP walking with the shield up, turned toward a Rebel; `shield-posture raise` / `lower` around a duel.
3. **MP as_oilrig, a Rebel bot shooting an exposed part**: the host is the VIP with the shield up; `setup <bot> 1 600 side`, `view`, `tactic aim-exposed`,
   `shoot 5` ok; also `front` standing and `front crouch`; screenshots of the bot firing, with the aimed part in the log.
4. **Flashbang on as_oilrig**: `flash` against the host VIP and against a bot VIP: ok; the host's white screen; the bot flanking.
5. **Frag and AWP on MP de_dust2_cz, `tf_mode classic`** (banned for Rebels on as_ maps, OQ-8.2): the host with the shield from a scratch loadout profile;
   `frag` ok (blast behind him, full damage), `awp` ok; screenshots of the throw.
6. **Press against the VIP** (D11): as_oilrig, a Rebel bot with only a rifle and no flashbang, the host VIP crouched facing it with the shield up:
   `press 8` ok (no fallback); a screenshot sequence (every 0.5 s, from above / side) of the bot working round to his side while firing.
   **Fallback against a non-VIP holder**: MP de_dust2_cz `tf_mode classic`, the host holding the shield from a scratch profile, a bot with only a rifle
   and no grenades: `retreat 8` ok, `reengage` ok; a side-view screenshot sequence (every 0.5 s) of the bot backing away while facing the host.
7. Regression: de_dust2_cz bomb round and fy_dust_c11 team round with bots (no shield in play): no `vsshield` line; `tf_test_vip botvip` (changed) ok;
   6 as_oilrig rounds with a bot VIP, round results logged.
8. **Real-build smoke**: MP as_oilrig with bots for 2 rounds and de_dust2_cz for 1 round, no `Host_Error`; SP fy_dust_c11 loads.

## 8. Done when

Every 7.1 self-test passes; every 7.2 stage ok in the 7.4 runs, screenshots and logs in the evidence folder; x64 test and real builds succeed; the
real-build smoke run is clean; the fork PR is merged and tagged; the hl PR bumps the gitlink, adds the plan and evidence and the OQ-8.4 convention line
(CLAUDE.md and the three wiring blocks identical); TACTICAL_FORCE.md has "Bots and the shield (P15ba.8)" and the corrected P15ba.6 VIP bullet.
