# P15ct.1 Bots open fire as soon as they can - architecture design

- **Task:** 39, P15ct.1, feature F22 (section P15ct of `features.md`).
- **Depends on:** none. Approved by the human 2026-12-29 (`hostage-rescue-p15ct/goal.md`, Q10 / H90: every game play). Design source: `hostage-rescue-p15ct/proposal.md` section 1 (C1-C4) and D6 (R1-R4, R6). R5 (hostage line of fire) is task 42.
- **Code read:** PrimeXT `tf-base-445` (worktree `D:\big-projects\hl-p15cs6`, branch `tf/p15cs6-acceptance`; the main checkout's submodule was not touched).
- **Scope:** multiplayer only (bots); every game play with bots (Default, Team Deathmatch, Free For All, Ghost, Zombie humans, VIP, bomb defuse, hostage rounds, classic).
- **Branches:** PrimeXT `tf/p15ct1-bot-fire` from the latest `tf-base-N`; `hl` `features/p15ct1-bot-fire` (gitlink bump, evidence, this plan).

## Goal

A bot that sees an enemy shoots as soon as its difficulty's reaction and turn allow: no hold for a fire-mode switch, a short pause after a burst while it moves, a fair sight-trace budget that never blinds every bot, a guard that shoots while it walks back, and a faster first turn for hard and expert bots.

## Database changes

None.

## API changes

None (no HTTP API). No wire message changes, no `tf_version.h` change.

## Environment variables

None. Server cvars (not environment variables):

| Cvar | Build | Default | Change |
|---|---|---|---|
| `tf_bot_trace_budget` | both | **2000** (was 600) | sight traces per second for all bots together, now shared per living bot (R3) |
| `tf_dev_botfire_old` | test only (new) | 0 | 1 = the pre-P15ct.1 rules (mode hold, 1 s burst pause while moving, 600 first-come budget with a denied trace = not seen, no fire on the leash walk, no fast first turn): the "before" of the evidence (the `tf_dev_rebel_old` pattern) |
| `tf_dev_bot_perception_time` | test only (new) | 0 | 1 = every 5 s one `TFBOTPERF perception bots=<n> frames=<n> avg-ms=<f> max-ms=<f>` line (the CPU cost of `tf_bot_perception::Update` per server frame, measured with `std::chrono::steady_clock`) |

## Design

### R1 - no hold for a fire-mode switch (C1)

The P15cf.4 switch state machine moves out of `CTfBot::WantTriggerMode` into a pure stepper, so the no-hold rule is testable:

- `game_shared/bot/tf_bot_weapon_tactics.h/.cpp` (pure) add:
  - `constexpr float kModeSwitchQuietS = 1.0f;` (no enemy Seen for this long before a switch may start).
  - `struct ModeSwitchState { bool active; int weaponId; int from; int presses; float start, lastPress, cooldownUntil; };`
  - `struct ModeSwitchIn { int weaponId; int current; int wanted; int supportedMask; tf_trigger::SwitchBlock block; float now; bool targetInSight; float sinceSeen; };`
  - `enum class ModeEvent : unsigned char { None, Started, Ok, GaveUp, Abandoned };`
  - `struct ModeSwitchOut { bool press; bool holdFire; ModeEvent event; };`
  - `ModeSwitchOut StepModeSwitch( ModeSwitchState &s, const ModeSwitchIn &in );`
- Rules of `StepModeSwitch`: `holdFire` is **always false** (the bot never holds the trigger for a switch). A switch starts or continues only when `!targetInSight && sinceSeen >= kModeSwitchQuietS`; a target in sight during a switch abandons it (`Abandoned`, state cleared, no press). Otherwise today's rules: wanted == current -> `Ok` (when a switch was active); unsupported wanted mode, cooldown running, or wanted 0 -> nothing; a deploy or reload block restarts `start` (no give-up while the weapon cannot answer); `kModeSwitchRetry` 0.6 s between presses; `kModeSwitchGiveUp` 1.5 s -> `GaveUp` and `kModeSwitchCooldown` 3 s; a weapon change ends the switch.
- `server/bot/tf_bot_tactics_run.cpp` `CTfBot::WantTriggerMode( CBasePlayer *pl, int mode, float now, bool targetInSight )` (signature changed in `server/bot/tf_bot.h`) becomes a thin adapter over `StepModeSwitch` (it keeps the `TFBOT firemode` log lines and the `m_tac` counters; `Abandoned` logs `result=abandoned why=target`). It returns `!out.holdFire` (always true).
- **Between contacts (the new place the switch happens):** a new `CTfBot::ModeUpkeep( CBasePlayer *pl, float now )` runs from the 10 Hz brain tick whenever the bot has no Seen enemy (`m_pc.seenCount == 0`): for a Rifle or Marksman weapon in hand it asks `WantTriggerMode( pl, WantedMode( kind, upkeepBand, mask, m_shortRoll ).mode, now, false )` where `upkeepBand` is the band of the bot's last contact this life, `Band::Medium` when none (the most common first contact; right after the round-start give). Zombie-match humans use `ZombieModeWant` as today. A melee, grenade or shield in hand does nothing.
- `FightStep` (`server/bot/tf_bot_brain.cpp`): `modeOk = WantTriggerMode( pl, want.mode, now, in.canAim )`; the line `if( !modeOk ) out.attack = false;` stays but can no longer fire. `in.semi` / `in.burst` keep following the mode the weapon is really in, so a Full-Auto rifle at 20 m fires short bursts (the P15cf.4 `shortBurst` rule) instead of waiting.
- `server/bot/tf_bot_ghost_run.cpp` (two calls, lines 252 and 430): same new argument (`targetInSight` = the ghost's target is aimable).
- `WantedMode` itself is unchanged, so `TestWantedMode` is unchanged.

### R2 - short burst pause while moving (C2)

- `game_shared/bot/tf_bot_combat.h/.cpp` (pure) add `float BurstMaxPause( Difficulty d, bool moving );` with `constexpr float kBurstPauseMoving[4] = { 1.0f, 0.6f, 0.35f, 0.2f };` (easy, normal, hard, expert) when moving; `kBurstMaxPause` (1.0 s) when standing still. `FireInput` gets `float maxPause = kBurstMaxPause;` (the default keeps every existing initialiser valid) and `DecideFire` compares `in.waited < in.maxPause` instead of `kBurstMaxPause`.
- `FightStep` sets `in.maxPause = BurstMaxPause( m_difficulty, moving )` with `moving = !tf_accuracy::IsStill( { onGround, speed2D } )`, the weapon's own "standing still" rule (on the ground and below `tf_accuracy::kStillSpeed` 10 u/s), so the bot waits for the accuracy exactly when the weapon can recover it.
- The difficulty table (`tf_bot_profile.cpp`) is not changed (out of scope), so `TestBotDifficultyRows` stays.

### R3 - a fair sight-trace budget (C3)

- New pure module `game_shared/bot/tf_bot_trace_budget.h/.cpp` (globbed by both CMake files):
  - `constexpr int kDefaultTraceBudget = 2000; constexpr int kPriorityPerThink = 3;`
  - `class TraceBudget { public: void SetBudget( int perSecond ); void BeginFrame( float now, int livingBots ); bool Take( int bot, bool priority ); int Used() const; int Denied() const; int Share() const; bool WindowClosed( float now, int &usedOut, int &deniedOut, int &botsOut ); };`
  - Rules: a 1 s window (a window older than 1 s, or a time that went backwards, starts a new one); `Share() = max( 3, budget / max( 1, livingBots ))` traces per bot per window; a non-priority trace is granted while the bot is below its share; a **priority** trace (the bot's current target, at most `kPriorityPerThink` per think) is always granted; a refused trace counts in `Denied()`. `WindowClosed` returns true once per closed window that had at least one denial (the caller logs it).
- `server/bot/tf_bot_perception.cpp`:
  - `TakeTrace()` becomes `TakeTrace( int bot, bool priority )` over one static `tf_bot::TraceBudget`; `RegisterCvars` sets `tf_bot_trace_budget` default **2000**; `tf_bot_perception::StartFrame()` (new, called from `tf_bot_manager`'s frame) calls `BeginFrame( now, livingBots )` and, when a window closed with denials, prints (both builds, `at_console`) `TFBOT trace-budget used=<n> denied=<n> bots=<n>`.
  - New `enum class SightResult : unsigned char { NotSeen = 0, Seen, Unknown };` and `SightResult SeeCheck( CBasePlayer *viewer, CBaseEntity *target, bool priority );` in `tf_bot_perception.h`: the cone and fog tests as today; a refused trace returns `Unknown` (never `NotSeen`). `bool Sees( viewer, target )` stays as a wrapper (`SeeCheck( ..., false ) == Seen`) for the other callers (ghost notice, `TFVISION`).
  - `Update()`: the bot's current target (`bot.TargetEnt()`, when hostile, alive and within the 2500 u sphere) is checked **first** with `priority = true`; then the sphere loop skips it. `Unknown` -> `mem.KeepSeen( ent, now )`; when that keeps the entry fresh the enemy is added to `pc.seen` from the remembered position (as if seen this think); a second `Unknown` in a row is not kept (the entry ages normally).
- `game_shared/bot/tf_bot_knowledge.h/.cpp`: `Entry` gets `unsigned char kept;` (reset by `Note`); `bool Memory::KeepSeen( int ent, float now );` refreshes `time` (not `pos`, not `firstSeen`) of a Seen entry that is still fresh (`now - time <= kSeenStale`) and has `kept == 0`, sets `kept = 1`, returns true; else false. So `firstSeen` survives a denied think and the reaction delay does not run again.

### R4 - a guard shoots while it walks back (C4)

- `GuardLeashStep` is consulted **after** the fire decision in `FightStep` (it is now `CTfBot::GuardLeashMove( CBasePlayer *pl, const Entry &te, unsigned short buttons, bool attack, float dt )`): when the leash refuses the chase (`!LeashAllowsChase(...)` and the bot is outside its 15 m area) it walks back to its post with `m_face` set on the target and `m_extraButtons = buttons` when `attack` is true and the target is within the weapon's useful range (`FireWhileClosing( kind, dist )`: shotgun 15 m, SMG 30 m, every other kind no limit), so the normal shot rules (`DecideFire`, the friend / hostage line, the aim error of `AimShot`) decide the shot; `StepWalk` already honours `m_face` and `Send` ORs `m_extraButtons`. Only the chase beyond the leash is refused. The knife inside the area keeps today's stand. Log unchanged (`TFBOTH leash slot= back`) plus `fire=<0|1>`.
- Task 42 reuses this for the zone holders (`Role::HoldZone`).

### R6 - a fast first turn for hard and expert

- `game_shared/bot/tf_bot_react.h/.cpp` (pure) add `constexpr float kFirstSightConeDeg = 30.0f, kFirstSightWindowS = 1.0f;` and `float FirstSightTurnScale( Difficulty d, float firstAngleDeg, float sinceFirstSeen, bool firedAtIt );` = `HitRowFor( d ).turnRate / RowFor( d ).turnRate` (hard 720 / 360 = 2.0, expert 900 / 540 = 1.67) when d is Hard or Expert, `firstAngleDeg <= 30`, `sinceFirstSeen < 1.0` and not yet fired at it; else 1.0. Easy and normal: always 1.0.
- `FightStep`: when the target changes (the `m_bandEnt != m_targetEnt` branch) the angle between the view and the target is latched in `m_firstSightAng`; `lookScale = fmaxf( lookScale, FirstSightTurnScale( m_difficulty, m_firstSightAng, now - te->firstSeen, m_firedFor == m_targetEnt ))`. Reaction delays (`DifficultyRow::reaction`) are unchanged.

### Hold-reason accounting and the reaction log

- New pure `game_shared/bot/tf_bot_fire_hold.h/.cpp`: `enum class HoldWhy : unsigned char { None = 0, Reaction, Turn, Mode, Burst, Budget, Hostage, Teammate, Leash, Other };`, `const char *HoldWhyName( HoldWhy );` (`none reaction turn mode burst budget hostage teammate leash other`), and `struct ContactLog { int target; float firstSeen, firstShot; float heldFor[10]; void Begin( int target, float firstSeen ); void Note( HoldWhy why, float dt ); bool Fire( float now ); HoldWhy Dominant() const; };` (`Dominant` = the reason held longest after the reaction delay, `Reaction` and `Turn` excluded; `None` when nothing else held).
- `FightStep` classifies each think where `out.attack` is false with a Seen target: reaction not over -> `Reaction`; not `inCone` -> `Turn`; hostage line -> `Hostage`; teammate line -> `Teammate`; burst wait -> `Burst`; a kept (budget-denied) Seen entry -> `Budget`; the old mode hold (only possible with `tf_dev_botfire_old 1`) -> `Mode`; the leash walk without a shot -> `Leash`. At the first shot of a contact (test build, `at_console`): `TFBOTREACT slot=<n> target=<n> first-seen=<t> first-shot=<t> delay=<s> difficulty=<d> weapon=<code> dist=<m> moving=<0|1> why-held=<HoldWhy>`; a contact that ends without a shot logs `first-shot=-1`.

### Test stage `tf_test_botreact` (test build)

New `server/bot/tf_bot_reaction_test.cpp` (`#ifdef TF_DEV_TESTS`, the `tf_test_bothit` pattern): `tf_test_botreact <bot#> <target#> rifle|smg|pistol <m> [moving]` gives the bot a gun of the kind (rifle `weapon_m4a1` born in Full-Auto so the Medium band would want Semi, smg `weapon_mp7`, pistol `weapon_hkusp`; unlimited ammo), turns it 20 degrees away from the god-mode target placed at `<m>` metres on a clear line, then makes the target visible; `moving` makes the bot strafe at its run speed. The stage waits for the `TFBOTREACT` line and prints `TFBOTREACTTEST kind= dist= moving= difficulty= delay= budget=<reaction + turn + 0.1> why-held= ok|FAIL` (ok: delay within the budget and why-held not mode / burst / budget). `tf_test_botreact all` runs the 18 cases (3 kinds x 8 / 15 / 30 m x standing / moving) for the bot's difficulty.

## Tests to define

All self-tests are in `client/tf_bot_selftest.cpp` (`tf_bot_selftest`, test build), registered in its run list.

- `TestModeSwitchNoHold` (R1): target in sight with wanted != current -> `holdFire` false and no press, every tick; a switch in progress + target appears -> `Abandoned`, no further press; no target for 0.5 s -> no press; no target for 1.0 s -> press, again only after 0.6 s; wanted reached -> `Ok`; 1.5 s without success -> `GaveUp` and no press for 3 s; deploy / reload block restarts the give-up clock; unsupported wanted mode -> nothing; weapon id change ends the switch; wanted 0 -> nothing.
- `TestBurstPauseMoving` (R2): `BurstMaxPause` per difficulty moving (1.0 / 0.6 / 0.35 / 0.2) and still (1.0 for every difficulty); an invalid difficulty gives normal; `DecideFire` with `maxPause` 0.2: waited 0.19 -> wait, 0.2 -> fire; default `maxPause` keeps the 1 s rule.
- `TestTraceBudgetShare` (R3): share = budget / bots (2000 / 20 = 100, minimum 3, 0 bots counts 1); a bot over its share is refused while another bot still gets traces; a priority trace is granted over the share; denials counted; a new window after 1 s resets; time going backwards resets; `WindowClosed` true once for a window with denials, false for one without.
- `TestSeenKeep` (R3): `KeepSeen` keeps a fresh Seen entry once (time refreshed, pos and firstSeen unchanged), refuses a second keep in a row, refuses a stale entry and a non-Seen entry; `Note` resets `kept`; `CanAimAt` after a keep uses the original `firstSeen`.
- `TestFirstSightTurn` (R6): hard 2.0 and expert 1.67 inside 30 degrees and 1 s; 30.1 degrees -> 1.0; after 1 s -> 1.0; after the first shot -> 1.0; easy and normal always 1.0.
- `TestFireHoldLog`: `ContactLog` dominant reason (burst held longest wins; reaction and turn never dominant; nothing held -> none); `HoldWhyName` of every value.
- **Existing tests that change (confirmed by the human with Q10, 2026-12-29):** `server/bot/tf_bot_tactics_test.cpp` `check mode <semi|auto|burst>`: now ok when the bot **fired at once in the mode its weapon had** (no hold) and, after the new `hide <s>` stage takes the target out of sight for at least 1 s, the weapon is in the expected mode (presses counted). `TestWantedMode` and the `TestBotCombat` burst cases need no change (the new field defaults to today's value); the design keeps them as they are.
- Every other bot self-test keeps passing; `TestNavSourcePriority` untouched.

## Files to create / change (PrimeXT)

- Create: `game_shared/bot/tf_bot_trace_budget.{h,cpp}`, `game_shared/bot/tf_bot_fire_hold.{h,cpp}`, `server/bot/tf_bot_reaction_test.cpp`.
- Change: `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}` (`StepModeSwitch`), `game_shared/bot/tf_bot_combat.{h,cpp}` (`BurstMaxPause`, `FireInput::maxPause`), `game_shared/bot/tf_bot_react.{h,cpp}` (`FirstSightTurnScale`), `game_shared/bot/tf_bot_knowledge.{h,cpp}` (`KeepSeen`, `Entry::kept`), `server/bot/tf_bot.h` (signatures, `m_firstSightAng`, `ContactLog m_contact`, `ModeSwitchState m_modeSw`), `server/bot/tf_bot_tactics_run.cpp`, `server/bot/tf_bot_brain.cpp` (`FightStep`, `ModeUpkeep` call), `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot_hostage_run.cpp` (`GuardLeashMove`), `server/bot/tf_bot_perception.{h,cpp}` (`SeeCheck`, `StartFrame`, priority, budget), `server/bot/tf_bot_manager.cpp` (calls `StartFrame`, registers the dev cvars), `server/bot/tf_bot_tactics_test.cpp` (`check mode`, `hide`), `client/tf_bot_selftest.cpp`.
- `hl`: `game/primext` gitlink, `plans/.../39. .../evidence/` notes (no large screenshots).

## Contract summary

```cpp
// tf_bot_weapon_tactics.h
ModeSwitchOut StepModeSwitch( ModeSwitchState &s, const ModeSwitchIn &in );
// tf_bot_combat.h
float BurstMaxPause( Difficulty d, bool moving );
// tf_bot_trace_budget.h
class TraceBudget;  // SetBudget, BeginFrame, Take( bot, priority ), WindowClosed
// tf_bot_knowledge.h
bool Memory::KeepSeen( int ent, float now );
// tf_bot_react.h
float FirstSightTurnScale( Difficulty d, float firstAngleDeg, float sinceFirstSeen, bool firedAtIt );
// tf_bot_perception.h
enum class SightResult : unsigned char { NotSeen = 0, Seen, Unknown };
SightResult SeeCheck( CBasePlayer *viewer, CBaseEntity *target, bool priority );
void StartFrame( void );
// tf_bot.h
bool WantTriggerMode( CBasePlayer *pl, int mode, float now, bool targetInSight );
void ModeUpkeep( CBasePlayer *pl, float now );
bool GuardLeashMove( CBasePlayer *pl, const tf_bot::Entry &te, unsigned short buttons, bool attack, float dt );
```

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch)

1. `tf_bot_selftest` all pass.
2. `tf_test_botreact all` for an expert bot (and one easy bot for contrast): every case ok.
3. Natural 5 v 5 bot rounds, before (`tf_dev_botfire_old 1`) and after: Default (hostage) on cs_office and cs_italy, Team Deathmatch on de_dust2_cz; a table per difficulty of the median and 90th percentile `delay`, and the `why-held` counts; after: no `mode`, `burst` or `budget`.
4. CPU: `tf_dev_bot_perception_time 1` with 20 bots (10 v 10, `maxplayers 21`), before and after: the after average is at most 0.2 ms per frame above the before; the `TFBOT trace-budget` lines (if any) counted.
5. Real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log`, no `Host_Error`).

## Done when

The self-tests and stages above pass in the test build; the evidence shows the expert first shot within reaction + turn + 0.1 s with no mode / burst / budget holds and the CPU limit met; clean x64 real and test builds; real-build smoke run clean; PrimeXT PR merged and tagged, `hl` PR bumps the gitlink.
