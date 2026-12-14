# P15bb.2: bots answer an attack fast, also from behind: architecture design

- **Task:** `p15bb2-bot-fast-hit-reaction/`. Feature **F15bb.2** (human 2026-12-14; Q8-Q11).
- **Depends on:** none. Builds on P15o phase B (memory, `CanAimAt`, tasks), P15ba.9 (blindness, `ReactionNow`, `m_face`), P15ba.6 (VIP desires).
  Independent of P15bb.1; if P15bb.1 merges first, the gun-target notion it adds is not needed here.
- **Branches:** fork `tf/p15bb2-bot-fast-hit-reaction` from the latest `tf-base-N`; hl `features/p15bb2-bot-fast-hit-reaction`.
- **Status: READY.** No open question.
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today

- `CBasePlayer::TakeDamage` (`server/player.cpp` line 338) calls `tf_bot_manager::OnDamaged( victim, inflictor, attacker )` for every damage above 0 to a
  bot, **before** the team-damage filter. `OnDamaged` takes `inflictor ? inflictor : attacker` and calls `CTfBot::NoteHit( from->origin )`: a memory
  entry `KnowSource::Hit` with `ent = -1` and `m_hitAt = now`. A fall or world damage passes the world's entvars (origin 0 0 0): today it notes a "hit" at
  the map origin. A teammate's shot (friendly fire on or off) is noted too.
- Nothing turns the bot. The hit raises `FightEnemy` to desire 90 only when the attacker is **already Seen**. A non-mission bot may walk to the hit
  position later (a hunt, at most once per 4 s, `BrainDecide` lines 230-244); a mission bot ignores it.
- `Sees()` needs the target inside the 100 degree view cone (`tf_bot_fov`). After the first sighting, `CanAimAt` waits `reaction` (0.50 / 0.35 / 0.22 / 0.12 s)
  from `firstSeen`. Turning runs at `turnRate` (150 / 240 / 360 / 540 deg/s). Perception and the brain run at 10 Hz.
- Worst case today for an attacker straight behind a hard bot that is not on a mission: it never turns unless the hunt makes it walk that way: seconds, or never.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Who is the attacker | Pure `tf_bot::AttributeHit( in )` on the facts the server passes: **Bullet / melee** when `attacker` is a living player, not the victim, hostile (`tf_bot_perception::IsHostile`): the reaction source is the attacker. **Blast** when the inflictor is not a player (a grenade) and its owner / `attacker` is a hostile player: the source is the thrower, but only if the bot **knows** him (a memory entry for his index with source Seen, LastSeen or Hit-attributed, not Server, newer than `kForgetSeen`). **None** for the world, a null attacker, the victim himself, a teammate, a non-player (a `trigger_hurt`, a fall, the bomb). | AC5 ("damage with no shooter causes no turn"), edge case "a grenade's blast: the bot turns toward the thrower only if he is known". |
| D2 | What the bot learns | The point the shot came from = the attacker's **eye position at the hit** (the direction a human reads from the damage indicator; never a reason to aim or fire: firing still needs an own sighting). Kept in the new `CTfBot::HitReact` state (attacker, point, first hit time, damage in the last second); `NoteHit` keeps writing the memory entry for the existing hunt logic, and **no longer** for kind None (the world-origin "hit" goes away). | Q10: turn toward where the shot came from; the knowledge contract (P15o design 5) stays: aim only at what it sees. |
| D3 | The time budget (AC1) | Per difficulty, a new pure table `HitReactRow { budget, turnRate, sightReaction }`: **easy 1.2 s / 300 deg/s / 0.40 s, normal 0.8 / 450 / 0.25, hard 0.5 / 720 / 0.12, expert 0.5 / 900 / 0.08.** While a reaction is active (D5) the bot turns at `turnRate` (only toward the hit source and its attacker; every other turn keeps `DifficultyRow::turnRate`), the brain and perception run at **20 Hz** (0.05 s) instead of 10 Hz, the first brain tick runs on the frame after the hit, and the attacker's `CanAimAt` uses `min( reaction, sightReaction )` (x2 when Dazzled, P15ba.9). Worst case for an attacker straight behind (180 degrees, he enters the 100 degree cone after 130): `0.05 + max( 180 / turn, 130 / turn + 0.05 + sightReaction )` = easy 0.93, normal 0.64, hard 0.40, expert 0.32 s, all inside the budget; the pure `WorstCaseAnswer( row, fov, tick )` computes it and a self-test pins it below the budget. | Q8 / Q9: 0.5 s hard and expert, 0.8 normal, 1.2 easy, from the first hit to the first aimed shot back. A man snaps round when shot; the slower ordinary turn rates stay for normal play. |
| D4 | First shots | `m_targetSince` is set when the attacker becomes the target, as today, so the aim starts at the low accuracy and rises (`AimAccuracy`, P15bb.3 values when that task lands). | AC6, Q11. |
| D5 | The reaction state machine (pure `tf_bot::StepHitReact`) | **Idle** -> on a D1 hit: **Turn** (attacker, point). Turn: the new task `AnswerHit` (appended `TaskId`, log name `answer`) stands still and turns the view to the point at the D3 rate; when the attacker is Seen, FightEnemy is pushed with desire `kAnswerDesire` 97 and the state goes **Engage**. Turn, the view within 10 degrees of the point and the attacker still not Seen for `kHiddenAfterTurn` 0.4 s -> **Cover**: `SeekCover` is pushed (the existing task, no fire: the knowledge rule forbids blind shots) and the state ends. Engage: FightEnemy keeps desire 97 until the attacker is dead or lost for 3 x reaction (then the P15o hunt rule, or for a mission bot nothing: it resumes its task), at most `kAnswerWindow` = budget + 3 s; then **Idle** and the desire falls back to 85 / 90. A new hit by the same attacker while active refreshes nothing but the point; a different attacker: D6. | AC2, AC3, AC4. |
| D6 | Several attackers | Pure `PickHitAttacker( cands, n, current )`: one already Seen wins; else the current one if he hit in the last 1 s; else the one with the most damage in the last 1 s; ties: the nearer. A switch is allowed at most every 0.5 s. | Edge case "turns to one it can fight". |
| D7 | Mission bots (AC4) | `AnswerHit` 97 and the answer FightEnemy 97 are above every mission task (Move 30, Camp 40, Plant 89, the VIP run-on 92, Defuse 95) and below EscapeFromBomb 100. A **defuser with 1.0 s or less of defuse left** keeps defusing (the reaction is dropped). After Engage ends the mission task is the highest again (resume). The P15ba.6 VIP rules (fight within 800 u, run on after a 5 s duel) apply again once the answer window ends. | Q10: "a bot on a mission also shoots back, then resumes its task". |
| D8 | Blindness (P15ba.9 edge case) | A **Blind** bot ignores hits for the reaction (it cannot see; its P15ba.9 retreat and blind fire run as today). A **Dazzled** bot reacts with the reaction doubled; the budget is not promised while dazzled. | Edge case "a flashbanged bot keeps its P15ba.9 blind behaviour". |
| D9 | Freeze, dead, paused | No reaction while the round is frozen, the bot is dead, or paused by a test (except the test that arms it). | |
| D10 | Bots and SP / MP | Bot code only, multiplayer only (the agreed exception); single-player NPC code is not touched. | |

## 2. Database / API / network / environment

None. No new cvar in the real game.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_react.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kAnswerDesire = 97.0f;		// above Defuse 95 / Retreat 96, below EscapeFromBomb 100
constexpr float kHiddenAfterTurn = 0.4f;	// s facing the point without a sighting -> cover
constexpr float kAnswerFaceTol = 10.0f;		// degrees
constexpr float kAnswerTick = 0.05f;		// s: brain + perception interval while a reaction is active
constexpr float kAnswerSwitchGap = 0.5f;
constexpr float kDefuseKeepLeft = 1.0f;
struct HitReactRow { float budget, turnRate, sightReaction; };
const HitReactRow &HitRowFor( Difficulty d );		// D3 table; unknown -> normal
float WorstCaseAnswer( const HitReactRow &r, float fovDeg, float tick );	// D3 formula
enum class HitKind : unsigned char { None = 0, Bullet, Blast };
struct HitFacts { bool attackerIsPlayer, attackerAlive, attackerIsVictim, attackerHostile, inflictorIsPlayer, attackerKnown; };
HitKind AttributeHit( const HitFacts &f );		// D1
struct HitCand { int ent; bool seen; float damage1s; float lastHitAgo; float dist; };
int PickHitAttacker( const HitCand *c, int n, int current, float sinceSwitch );	// D6; -1 none
enum class ReactPhase : unsigned char { Idle = 0, Turn, Engage };
struct ReactIn { ReactPhase phase; bool newHit; bool attackerSeen; bool attackerGone; float viewErrDeg; float facedUnseenFor; float sinceStart; float budget; bool blind; bool defuseAlmostDone; };
struct ReactOut { ReactPhase phase; bool pushAnswer, pushFight, pushCover, end; };
ReactOut StepHitReact( const ReactIn &in );		// D5, D7, D8
const char *ReactPhaseName( ReactPhase p );		// "idle" "turn" "engage"
}
```

### 3.2 Engine-free shared types

`TaskId` gains `AnswerHit` appended before `Count` (`game_shared/bot/tf_bot_types.h`); `TaskStack::DefaultDesire( AnswerHit )` = 97; the log-name table in
`tf_bot_brain.cpp` gains `"answer"`.

### 3.3 Server

- `server/bot/tf_bot_manager.cpp` `OnDamaged`: builds `HitFacts` (attacker entity, its team via `IsHostile`, inflictor is a player, the bot's memory for
  the thrower) and calls `CTfBot::OnHit( attackerEnt, kind, eyePoint, damage, now )`; `NoteHit` is called only for kind != None.
- `server/bot/tf_bot.h`: `struct HitReact { tf_bot::ReactPhase phase; int attacker; Vector point; float startAt, facedUnseenAt, switchAt; struct { int ent; float
  dmg; float at; } recent[4]; };` `HitReact m_react;` `void OnHit( int attacker, tf_bot::HitKind k, const Vector &point, float dmg, float now );`
  `void AnswerStep( CBasePlayer *pl, float dt );` `void ReactTick( CBasePlayer *pl, float now );` `float ReactionFor( int ent, float now ) const;`
  `const HitReact &ReactNow() const;`
- `server/bot/tf_bot.cpp` `RunAlive`: the brain interval is `kAnswerTick` while `m_react.phase != Idle`; `OnHit` sets `m_nextBrain = now`.
- `server/bot/tf_bot_brain.cpp`: `BrainDecide` calls `ReactTick` after the target pick (it pushes / removes `AnswerHit`, sets the FightEnemy desire 97 for the
  attacker in Engage, pushes SeekCover); `RunTask` runs `AnswerStep` (stand, turn at `HitRowFor().turnRate`); `FightStep` and `MeleeFightStep` use
  `ReactionFor( m_targetEnt, now )` and, while the target is the reaction's attacker, `Look` at the D3 rate.
- `server/bot/tf_bot_retreat.cpp`: `ReactionFor` beside `ReactionNow` (min with `sightReaction` for the attacker, x2 Dazzled).
- New `server/bot/tf_bot_react_test.cpp` (`#ifdef TF_DEV_TESTS`): `tf_test_bothit` (6.2).

### 3.4 Logs (both builds)

- `TFBOT hit-react slot=<n> attacker=<ent> kind=<bullet|blast> angle=<deg off the view> seen=<0|1> phase=<turn|engage>` (on start and on an attacker switch).
- `TFBOT hit-ignored slot=<n> why=<world|self|teammate|unknown-thrower|blind|frozen|defusing>` (at most 1/s, `at_aiconsole`).
- `TFBOT hit-answer slot=<n> attacker=<ent> first-shot=<s since the first hit> budget=<s> difficulty=<name>` on the first `fire` at the attacker.
- `TFBOT hit-cover slot=<n> attacker=<ent> after=<s>` when the attacker stayed hidden.

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_react.{h,cpp}` (new) | 3.1 |
| fork | `game_shared/bot/tf_bot_types.h`, `tf_bot_tasks.cpp` | 3.2 |
| fork | `server/bot/tf_bot.h`, `tf_bot.cpp`, `tf_bot_brain.cpp`, `tf_bot_retreat.cpp`, `tf_bot_manager.cpp` | 3.3 |
| fork | `server/bot/tf_bot_react_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt` | the test command, the new files |
| fork | `client/tf_bot_selftest.cpp` | 6.1 |
| fork | `TACTICAL_FORCE.md` | "Bots answer fire (P15bb.2)": D1-D9; the P15o "Tasks" line gains AnswerHit 97 |
| hl | plan folder | implementation plan, evidence, gitlink bump |

## 5. Edge cases

- The attacker dies before the bot turns: Engage never starts; Turn ends after the facing + 0.4 s with no sighting -> the attacker is gone (`attackerGone`):
  the state ends without cover (nobody to hide from).
- Hit while throwing a grenade: the existing `hit` abort fires (P15ba.10), then the reaction runs.
- Hit while retreating blind (P15ba.9): ignored (D8).
- Hit through a wall by a sniper (attacker never visible): Turn, then Cover; no blind shot.
- Spawn-protected attacker (TDM, P15s): he may still be hidden from the target choice; the reaction turns the bot, the fight starts when his 3 s end.
- Bots in free-for-all: every other player is hostile; the same rules.

## 6. Tests

### 6.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotHitReactRows`: the four rows pinned; budgets 1.2 / 0.8 / 0.5 / 0.5; `WorstCaseAnswer( row, 100, 0.05 )` below the budget for every difficulty and
  increasing from expert to easy; unknown difficulty -> normal row.
- `TestBotHitAttribution`: bullet from a hostile player -> Bullet; the same attacker dead -> None; self -> None; teammate -> None; world / no attacker -> None;
  a grenade (inflictor not a player) by a hostile known thrower -> Blast, unknown -> None, by a teammate -> None.
- `TestBotPickHitAttacker`: Seen beats unseen; the current kept within 1 s; most damage next; nearer on a tie; the 0.5 s switch gap; empty -> -1.
- `TestBotStepHitReact`: Idle + new hit -> Turn + pushAnswer; Turn + seen -> Engage + pushFight; Turn, faced 0.4 s unseen -> pushCover + end; Turn, attacker gone ->
  end, no cover; Engage + gone -> end; the window (budget + 3 s) -> end; blind -> stays Idle; `defuseAlmostDone` -> Idle; names.
- Existing self-tests unchanged (`TestBotProfile` keeps its rows: the reaction rows are a new table).

### 6.2 `tf_test_bothit <bot#> <stage> [args]` (server, test build; `TFBOTHITTEST stage=<s> ... ok|FAIL`)

- `setup <attacker#> <dist> <behind|side|front>`: places the attacker (a paused bot or the host) at the distance and bearing from the victim bot, the victim
  facing away for `behind`; the attacker in plain sight once the victim turns.
- `shot [n]`: applies a real hit (`TakeDamage` with the attacker as inflictor and attacker, 5 damage, `DMG_BULLET`) n times (default 10 trials, re-setting
  between them); ok when every trial logs `hit-answer` with `first-shot <= budget` of the bot's difficulty; prints min / mean / max.
- `live`: the attacker bot is ordered to fire at the victim's back with its own gun (`tf_dev_bot_target`-style order); ok as `shot`, the time from the
  victim's first `TFSHOT hit` on it.
- `hidden`: the attacker is placed behind a wall (the test picks a node with no line of sight to the victim's turned eye); ok when `hit-cover` is logged, no
  `TFBOT fire` / `lastseen fire` from the victim in 3 s.
- `world`: `TakeDamage` from the world (and once with a teammate as attacker); ok when `hit-ignored why=world|teammate` and the view yaw moved less than 5 degrees in 1 s.
- `mission`: the victim is a C4 carrier (or the bot VIP on as_oilrig) walking its route; ok when it answers (`hit-answer`), the test kills the attacker, and the
  victim's task is its mission task again within 3 s.
- `blast <known|unknown>`: an M61 owned by the attacker explodes beside the victim; ok when `known` gives `hit-react kind=blast` and `unknown` gives
  `hit-ignored why=unknown-thrower`.
- `flash`: the victim is blinded first (P15ba.9 `tf_test_botblind`), then shot: ok when `hit-ignored why=blind` and the P15ba.9 retreat runs.

### 6.3 Existing tests that must change

None.

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture, MP `+maxplayers 6`)

1. Self-tests green.
2. de_dust2_cz `tf_mode classic`: `shot` and `live` for one bot per difficulty from `behind`, `side` and `front`: the min / mean / max table per difficulty in
   `evidence/extract-times.txt`; every max within its budget (**hard and expert <= 0.5 s**, AC7). A screenshot sequence (every 0.1 s, from above) of an expert
   bot shot from behind turning and firing.
3. `hidden`, `world`, `blast known|unknown`, `flash` ok.
4. `mission` ok on de_dust2_cz (a C4 carrier) and as_oilrig (the bot VIP; and an escort).
5. A 5-round de_dust2_cz match with 8 bots (2 per difficulty): every `hit-react` line followed by a `hit-answer` or `hit-cover`; the count of `hit-answer` per
   difficulty and the share inside the budget (expected 100 % in the open; a miss must have a logged reason such as `dazzled`).
6. Real-build smoke: MP de_dust2_cz with bots for 2 rounds, no `Host_Error`; SP fy_dust_c11 loads.

## 7. Risks

- Harder bots: a hard / expert bot now punishes a flank from behind; this is the request. The evidence match logs the round results.
- 20 Hz ticks during a reaction double the trace cost of that bot for at most a few seconds; the shared trace budget (`tf_bot_trace_budget` 600 / s) still caps it.

## 8. Done when

6.1 self-tests pass; the 6.2 stages are ok in the 6.4 runs with the time table and screenshots in the evidence folder; x64 test and real builds succeed; the
real-build smoke run is clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence; TACTICAL_FORCE.md updated.
