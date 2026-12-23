# P15cf.11: The ghost runs at 250 u/s, and a fleeing Rebel bot always runs: architecture design

- **Task:** P15cf.11 (`plans/2026-12-21_2026-12-25/p15cf11-ghost-run-250/`), feature F15cf.11 (follow-up). Multiplayer only (Ghost, bots).
- **Depends on:** P15cf.7 (opacity curve), P15cf.8 (the ghost factor, physics key `tfgh`), P15cf.10 (Rebel bot flee, walk cap). All merged at
  fork tag `tf-base-337`.
- **Branches:** fork `tf/p15cf11-ghost-run-250` from `tf-base-337` (tag `tf-base-338` after merge); hl `features/p15cf11-ghost-run-250`.
- **Status: ready.** Existing self-tests change (listed below); the change is approved by decision 31, so this task is not blocked.
- **Author:** architect agent, 2026-12-23. Code read at fork `7be52790` (`tf-base-337`, worktree `D:\big-projects\hl-p15cf1`). No production code.

## Goal

A living ghost runs at 250 u/s with the knife (his weapon / shield speed x 250 / 147.5), crouches at the P15cf.8 speed (about 54.0 u/s, silent),
walks at 68.75 u/s (silent), fades to 10 % only at 250 u/s, and a fleeing Rebel bot runs all the way to its safe spot. The server and the client
prediction agree; nothing changes for the Special Force, the other game plays or single-player.

## Findings (code at tf-base-337)

| Topic | Fact |
|---|---|
| One factor today | `tf_speed::kGhostSpeedFactor` 1.1 and `kGhostRunSpeed` = 147.5 x 1.1 (`game_shared/weapons/tf_speed.h:27-28`). The same factor feeds the run (`EffectiveMaxSpeed`, server `server/player.cpp:2587-2589`, prediction `client/weapon_predicting_context.cpp:154-156`) and the crouch floor (`CrouchMoveScale` / `CrouchCommandScale`, `PM_Duck` `game_shared/playermove.cpp:1816-1820`). |
| Crouch would break | With one factor 1.695 the crouch would be max( 0.333 x 250, 49.1 x 1.695 ) = 83.3 u/s: above the run threshold 75 (heard, and 54 % faster than decision 28 allows). The crouch must use its own factor. |
| Engine cap | `pmove->maxspeed = movevars.maxspeed` (`sv_maxspeed`, engine default **320**, `engine/server/sv_main.c:88`, `sv_pmove.c:551`); `PM_CheckParamters` takes min( `clientmaxspeed`, `sv_maxspeed` ) (`playermove.cpp:2656-2660`). Nothing in the game code, `content/tactical-force/*.cfg`, the menu or `scripts/` sets `sv_maxspeed`, so 250 is **not clamped by default**. A server operator could lower it; the design guards that from the game DLL (D11.4). |
| Client command | `cl_forwardspeed` / `cl_backspeed` / `cl_sidespeed` default 400 (`client/input.cpp:856-858`): above 250, so the command is not the limit. A player who lowered them in his own config gets his own setting (not changed, noted in `TACTICAL_FORCE.md`). |
| Jumps | `PM_Jump` is the stock 45 u jump (`sqrt( 2 x 800 x 45 )` = 268 u/s up, `playermove.cpp:2398-2402`), the same as Counter-Strike's; `PM_PreventMegaBunnyJumping` caps at 1.7 x maxspeed (425 for a ghost). A 250 u/s ghost jumps exactly as far as a CS knife runner (about 168 u, 4.3 m), and the evidence maps (de_ / cs_ / as_ CS maps) were built and clipped for CS players at 250 u/s. No new way out is expected; the evidence checks it. |
| Grenade throw | `tf_grenade::RangeFor` clamps the run fraction to 1 (`tf_grenade.cpp:130-138`): a ghost's flashbang lands no farther than the M84 run range. No change. |
| Bots | Every bot step sends `pev->maxspeed` as its command (`server/bot/tf_bot.cpp:592`, `tf_bot_brain.cpp:148`...), so a Rebel bot gets 250 with no bot change. Node reach is at least 24 u (`tf_nav_follow.cpp:170-174`); at 60 server frames a second a 250 u/s bot moves 4.2 u a frame, far less than the 48 u reach circle, and the move direction is computed from the path, not from the view (`MoveFromDirection`), so a slow view turn does not overshoot. The SyPB waypoint files (`.pwf`) and their jump links were authored for CS bots running at 250. |
| Walk cap | `CTfBot::GhostRebelStep` decides `run` (D10.3 safe-to-run, D10.9 rush, D10.6 attack) and sets `m_moveCap = run ? 0 : kMinMaxSpeed` (`server/bot/tf_bot_ghost_run.cpp:606-761`); `CTfBot::Send` applies it (`tf_bot.cpp:106-115`). A flee (`g.flee == 1`) does not set `run`, so a flee in view walks: the cause of the P15cf.10 deaths. |
| Opacity | `tf_ghost_rules::EnemyOpacity` interpolates from `kMinMaxSpeed` to `tf_speed::kGhostRunSpeed` (`game_shared/tf_ghost_rules.cpp:116`): it follows the constant, no code change. |

## Decisions

| # | Decision |
|---|---|
| D11.1 | **Run (D27).** `tf_speed::kGhostRunSpeed = 250.0f` is the named source value (the human-named exception to "never a CS number"); `kGhostSpeedFactor = kGhostRunSpeed / kBaseMaxSpeed` (1.6949) is the run factor `EffectiveMaxSpeed` multiplies after the weapon / shield penalty, unchanged call sites (server `player.cpp`, prediction, `tf_test_ghost speed`). Knife 250.0, shield 117.5 x 1.6949 = 199.15 u/s. Frozen (1 u/s), dead and observing (0) never multiplied, as today. |
| D11.2 | **Crouch (D28), decoupled.** New `tf_speed::kGhostCrouchFactor = 1.1f` and the pair `tf_speed::SpeedFactors { run, crouch }` (`kPlainFactors` {1, 1}, `kGhostFactors` {kGhostSpeedFactor, kGhostCrouchFactor}). The crouch functions take `SpeedFactors` instead of one float: the crouched top speed is the crouched top speed of the same load **without** the run factor, times the crouch factor: `scale = max( kCrouchFactor x crouch / run, kMinCrouchSpeed x crouch / maxspeed )`, never above 1. Plain factors give exactly today's expression (bit-identical: `max( 0.333, 49.1 / maxspeed )`). Ghost: 54.03 u/s under every load (knife: max( 0.2161, 0.2161 ) x 250; shield: 54.03 / 199.15 = 0.2713 x 199.15), named `kGhostCrouchSpeed = kMinCrouchSpeed x kGhostCrouchFactor`; below 75, silent. |
| D11.3 | **One key, both factors.** The physics key `tfgh` and its setter `tf_ghost_server::SyncPhysKey` are unchanged. `tf_speed::FactorsFromKey( value )` -> `kGhostFactors` for "1", else `kPlainFactors`; `GhostFactorFromKey( value )` stays and returns `FactorsFromKey( value ).run` (the prediction's `EffectiveMaxSpeed` call is unchanged). `PM_Duck` reads `FactorsFromKey` once and passes the pair to `CrouchMoveScale` / `CrouchCommandScale`. Server and prediction read the same key and the same constants: no new prediction path (D31). The client computes its own maxspeed (it does not read back the networked value except for the freeze), so delta quantisation of 199.15 plays no part, as with 129.25 today. |
| D11.4 | **Engine cap guard (edge case "a server setting that caps player speed").** `sv_maxspeed` (default 320) is not binding. If a server sets it below 250 during a Ghost match, `tf_ghost_server::Frame` raises it to exactly `kGhostRunSpeed` (`CVAR_SET_FLOAT`), checked once a second, only while `MatchOn()`, never lowered, never restored. Raising it is harmless for every non-ghost: their own `clientmaxspeed` (at most 147.5, 1 frozen) is the lower bound in `PM_CheckParamters`; dead players do not move; spectators use `sv_spectatormaxspeed`. `sv_maxspeed` is `FCVAR_MOVEVARS`, so the client's prediction gets the new value with the movevars (parity). Pure rule `tf_ghost_rules::MaxSpeedCvarRaise( matchOn, current )` -> the value to set, or 0 to leave it. Log (both builds): `TFGHOST maxspeed raised from=<v> to=250`. The engine is not edited. |
| D11.5 | **Walk** unchanged: the client walk key (68.75, `WalkCommandScale` caps diagonals) is a command, not maxspeed; silent (`FootstepHeard`). **Ladder** unchanged (`MAX_CLIMB_SPEED`). **Swimming** keeps P15cf.8's choice: it clips to maxspeed on both sides, so the run factor applies in water (about 200 u/s after the water 0.8). A run that turns into a crouch decelerates through friction and may be heard for the fraction of a second it is above 75 u/s: accepted, the same as a Special Force runner who crouches. |
| D11.6 | **Opacity (D29)** follows `kGhostRunSpeed` with no code change: 5 % at or below 68.75, 7.5 % at 159.375, 10 % at and above 250. A shield ghost at full run (199.15) is **8.6 %** (renderamt 22): the description's "about 8.3 %" is an arithmetic slip; the linear rule of decision 29 governs. |
| D11.7 | **A fleeing bot always runs (D30).** New pure rule `tf_bot::GhostStepRuns( const GhostStepIn & )` -> `GhostRunWhy` with precedence **Flee > Attack > Rush > Safe > Walk**: `fleeing` (`g.flee == 1`, on the way to the spot) always runs; otherwise exactly today's D10.3 / D10.6 / D10.9 result. `GhostRebelStep` builds the input and sets `run` / `why` from it; the log line `TFBOT ghost-move mode=run why=flee` marks the flee run. Hiding at the spot (`flee == 2`) is still (no cap question). A flee with "no spot" (`flee` stays 0, `note=no-spot-fights-back`) keeps decision 26 and the knife fight-back (unchanged). The bomb carrier that flees keeps the bomb and runs (the rush is subsumed). `g.walkUntil` (the 1 s run hold) is still refreshed during the flee, so after a resume the bot walks until it is safe again (decision 26 unchanged). |
| D11.8 | **Flee bookkeeping for the evidence.** On the bot reset that ends a life (`tf_bot_brain.cpp:85`, before `m_gr = GhostRebel()`), a bot that is dead with `flee == 1` logs `TFBOT ghost-flee slot=<n> died state=fleeing since=<s>`, with `flee == 2` `... died state=hiding since=<s>` (`since` = seconds from `fleeStartAt`); a round reset of a living bot logs nothing. The test-build line `ghost-flee-walk` gains `cap=<0|1>` (the walk cap of this step). |
| D11.9 | **Bots at 250 (edge case).** No navigation change: the reach circle, the 5 s "no nearer -> drop the spot" rule, `TakeoffReady` jumps and the walk cap's `m_capFree` for jump / ladder / swim links are unchanged and remain valid (Findings). The evidence compares `TFBOT stuck` lines per Rebel-bot minute and the `unreachable` flee drops against `run-b-match.log`. `TestNavSourcePriority` keeps passing; the match runs on de_dust2_cz (a `.pwf` map, waypoints win). |

## Database changes / API changes / Environment variables

None. No new cvar (the guard changes the existing engine cvar `sv_maxspeed` only when needed); the physics key `tfgh` is unchanged.

## Contract

```cpp
// game_shared/weapons/tf_speed.h
// P15cf.11 (D27, human 2026-12-23: "I want to use speed 250 for ghost"): a ghost's full run with the knife is 250 u/s, a named exception to "never a CS number"
constexpr float kGhostRunSpeed = 250.0f;
constexpr float kGhostSpeedFactor = kGhostRunSpeed / kBaseMaxSpeed;	// 1.6949: the run factor, after the weapon / shield penalty (shield 199.15)
constexpr float kGhostCrouchFactor = 1.1f;				// D28: the crouch keeps P15cf.8's +10 %
constexpr float kGhostCrouchSpeed = kMinCrouchSpeed * kGhostCrouchFactor;	// 54.03 u/s under every load
struct SpeedFactors { float run; float crouch; };
constexpr SpeedFactors kPlainFactors = { 1.0f, 1.0f };
constexpr SpeedFactors kGhostFactors = { kGhostSpeedFactor, kGhostCrouchFactor };
SpeedFactors FactorsFromKey( const char *value );		// "1" -> kGhostFactors; nullptr, "", "0", anything else -> kPlainFactors
float GhostFactorFromKey( const char *value );		// unchanged signature: FactorsFromKey( value ).run
// replaces the float speedFactor overloads (no float overload is kept: a call with a bare factor must not compile)
float CrouchMoveScale( float maxspeed, SpeedFactors f = kPlainFactors );	// max( kCrouchFactor x crouch / run, kMinCrouchSpeed x crouch / maxspeed ), <= 1; NaN / zero / negative / +inf factors count as 1
float CrouchCommandScale( float maxspeed, float inputMagnitude, SpeedFactors f = kPlainFactors );	// top = maxspeed x CrouchMoveScale( maxspeed, f ); rest unchanged
static_assert( kGhostRunSpeed > kRunThreshold && kGhostCrouchSpeed < kRunThreshold && kMinMaxSpeed < kRunThreshold, "a ghost run is heard; his crouch and walk are not" );
static_assert( kGhostCrouchSpeed > kMinCrouchSpeed && kGhostRunSpeed > kBaseMaxSpeed, "a ghost is faster than the Special Force" );
// (the old assert on kBaseMaxSpeed * kGhostSpeedFactor is replaced by the first one)

// game_shared/tf_ghost_rules.h
// D11.4: the sv_maxspeed a Ghost match needs: kGhostRunSpeed when matchOn and current < kGhostRunSpeed (NaN counts as too low), else 0 (leave it)
float MaxSpeedCvarRaise( bool matchOn, float current );

// game_shared/bot/tf_bot_ghost.h
// P15cf.11 (D30): the speed of a Rebel ghost bot's step. Flee > Attack > Rush > Safe > Walk.
enum class GhostRunWhy : unsigned char { Walk = 0, Safe, Rush, Attack, Flee };
struct GhostStepIn { bool fleeing; bool safeRun; bool runHoldOver; bool rush; bool attackRun; };	// attackRun = atkSafe && !chargeWant
GhostRunWhy GhostStepRuns( const GhostStepIn &in );	// Walk only when nothing asks for a run; Safe needs safeRun && runHoldOver
const char *GhostRunWhyName( GhostRunWhy w );		// "walk" "safe" "rush-plant" "attack" "flee" (the existing log words kept)
inline bool Runs( GhostRunWhy w ) { return w != GhostRunWhy::Walk; }
```

`GhostRebelStep` keeps its walk-reason words for the Walk case (`sf-near` / `in-view`), so the existing log lines read as before.

## Files to change

Fork (`redplane/PrimeXT`):
- `game_shared/weapons/tf_speed.{h,cpp}`: D11.1 - D11.3 (constants, `SpeedFactors`, `FactorsFromKey`, crouch functions, asserts, comments).
- `game_shared/playermove.cpp`: `PM_Duck` reads `FactorsFromKey` and passes the pair (comment P15cf.11).
- `server/player.cpp`, `client/weapon_predicting_context.cpp`: comments only (the "+10 %" wording becomes "the ghost run factor"); calls unchanged.
- `game_shared/tf_ghost_rules.{h,cpp}`: `MaxSpeedCvarRaise`; the opacity comment names 250.
- `server/tf_ghost_server.cpp`: the once-a-second `sv_maxspeed` guard in `Frame` (D11.4).
- `game_shared/bot/tf_bot_ghost.{h,cpp}`: `GhostRunWhy`, `GhostStepIn`, `GhostStepRuns`, `GhostRunWhyName`.
- `server/bot/tf_bot_ghost_run.cpp`: `GhostRebelStep` uses `GhostStepRuns` (D11.7); `ghost-flee-walk` gains `cap=` (D11.8).
- `server/bot/tf_bot_brain.cpp`: the died-while-fleeing line in the reset (D11.8).
- Tests: `client/tf_ghost_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_ghost_test.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp`
  (below).
- `TACTICAL_FORCE.md`: the "Ghost speed" bullet (`TACTICAL_FORCE.md:2010`) rewritten for P15cf.11 (run 250 / factor, crouch 1.1 decoupled, walk,
  ladder, swim, the `sv_maxspeed` guard, the client's own `cl_forwardspeed`), the P15cf.7 opacity bullet (10 % at 250), the P15cf.10 bot bullet
  (a flee always runs).

hl (`redplane/tactical-force`):
- `game/primext` gitlink -> `tf-base-338`.
- `CLAUDE.md` and the three identical wiring blocks in `.claude/agents/architect.md`, `developer.md`, `product-owner.md`: the "Real-life movement
  speed" bullet gains **"Ghost exception (P15cf.11, 2026-12-23): a living ghost (a Rebel of a Ghost match) runs at 250 u/s
  (`tf_speed::kGhostRunSpeed`, factor 250 / 147.5 after the weapon / shield penalty), a human-named exception to 'never a CS number'; his crouch
  stays +10 % (`kGhostCrouchFactor`, about 54 u/s, silent) and his walk 68.75 u/s."** Keep the three blocks identical.
- **Plan files:** the P15cf sections of `plans/2026-12-21_2026-12-25/goal.md`, `features.md` and `architecture.md` are uncommitted in the main
  working tree (the "Follow-up P15cf.11" goal section, the F15cf.11 row and the architecture P15cf.11 subsection). The developer includes these
  three files, `p15cf11-ghost-run-250/description.txt`, this design, the implementation plan and the evidence in the hl PR (copy them from the
  main working tree into the worktree if the worktree does not have them; do not edit `description.txt`).

## Tests to define

**Existing tests that change (approved by decision 31; updated, not deleted):**

| Test | Lines (tf-base-337) | Change |
|---|---|---|
| `client/tf_ghost_selftest.cpp` `TestEnemyOpacity` | 165-167 | half way ( 68.75 + 250 ) / 2 = 159.375 -> 7.5 %; 250 and 300 -> 10 %; add 162.25 -> about 7.58 % (no longer full) |
| `client/tf_ghost_selftest.cpp` `TestRenderAmt` | 179, 183 | `run` at `kGhostRunSpeed` (250) -> 26; add a shield run 199.15 -> 22 |
| `client/tf_ghost_selftest.cpp` `TestGhostSpeed` | 194-236 | 162.25 -> 250; shield 129.25 -> 199.15; "exactly x 1.1" -> "exactly x kGhostSpeedFactor"; the crouch block moves to `SpeedFactors` (below) |
| `server/tf_ghost_test.cpp` `tf_test_ghost view` | 317-320, 335 | running 162.25 -> 250 (26); half way 115.5 -> 159.375 (19-20); teammate run at 250 (102) |
| `server/tf_ghost_test.cpp` `CmdSpeed` | 346 (comment), 361 | the comment ("1.1 x", "162.25") -> the run factor and 250; the expression is unchanged (it uses the constant) |

`client/tf_weapons_selftest.cpp:1820-1861` (the plain crouch rows) does not change: the default `kPlainFactors` keeps every value bit-identical.

**New / rewritten checks:**

`client/tf_ghost_selftest.cpp` `TestGhostSpeed`:
- `kGhostRunSpeed` == 250, `kBaseMaxSpeed x kGhostSpeedFactor` within 0.001 of 250; `EffectiveMaxSpeed( true, false, true, 0, false, kGhostSpeedFactor )`
  and with no weapon = 250; shield (penalty 30) = 117.5 x 1.6949 = 199.15 (0.01); every penalty -10..600 step 5: factor 1 == today's, ghost == plain x
  factor; frozen = 1, dead = 0, observing = 0; NaN / 0 / negative factor -> 147.5.
- `FactorsFromKey`: "1" -> {1.6949, 1.1}; "0", "", nullptr, "yes", "11" -> {1, 1}; `GhostFactorFromKey( "1" )` == `FactorsFromKey( "1" ).run`.
- Crouch, ghost: knife maxspeed 250 x `CrouchMoveScale( 250, kGhostFactors )` = 54.03 (0.02) = `kGhostCrouchSpeed`; for every penalty 0..80 step 5
  (the shield included) the ghost crouched top = 1.1 x the Special Force crouched top under the same penalty (0.05) and < 75; shield: Special Force
  49.12, ghost 54.03; `CrouchCommandScale( 250, input, kGhostFactors )` at 68.75 and 400 gives 54.03; frozen / maxspeed 0 -> `kCrouchFactor`.
- Crouch, plain: `CrouchMoveScale( m ) == CrouchMoveScale( m, kPlainFactors )` and the 2-argument `CrouchCommandScale` likewise, exact (`==`) for
  m = 1..400 step 40, and `CrouchMoveScale( m, kPlainFactors ) == max( kCrouchFactor, kMinCrouchSpeed / m )` capped at 1 (bit-identical rule).
- Factor guard: `SpeedFactors{ NaN, 0 }` and `{ -1, inf }` crouch exactly as plain.
- Walk and steps: `WalkCommandScale( 97.2, 68.75 ) x 97.2` = 68.75; `!FootstepHeard( false, 68.75 )`, `!FootstepHeard( false, kGhostCrouchSpeed )`,
  `FootstepHeard( false, kGhostRunSpeed )`, `FootstepHeard( false, 199.15 )`.
- Special Force unchanged: `EffectiveMaxSpeed( ..., factor 1 )` 147.5 with the knife, 117.5 with the shield; `kBaseMaxSpeed` 147.5, `kMinMaxSpeed`
  68.75, `kMinCrouchSpeed` 49.12 pinned.

`client/tf_ghost_selftest.cpp` new `TestMaxSpeedCvarRaise`: (on, 320) -> 0; (on, 250) -> 0; (on, 200) -> 250; (on, 0) -> 250; (on, NaN) -> 250;
(off, 100) -> 0.

`client/tf_bot_selftest.cpp` new `TestGhostStepRuns`:
- fleeing with every other input false (not safe, hold not over, no rush, no attack) -> Flee (runs): "a fleeing bot is never walk-capped"; fleeing
  with rush -> Flee; fleeing with safe -> Flee.
- not fleeing: all false -> Walk; safe && !holdOver -> Walk; safe && holdOver -> Safe; rush -> Rush; attackRun -> Attack; attack beats rush and safe:
  "a non-fleeing bot keeps decision 26" (the 16 combinations of the four non-flee inputs against a table of today's expression
  `( safe && hold ) || rush || attack`).
- `GhostRunWhyName` returns the five words; `Runs( Walk )` false, every other true.

`server/bot/tf_bot_ghost_rebel_test.cpp` (`tf_test_ghostrebel`): new stage `fleerun`: from the `flee` set-up (the dummy Special Force player
facing the bot, so it is in view and not safe to run), the per-frame tracker records the top 2D speed while `g.flee == 1` and the frames where the
walk cap was on (`m_moveCap > 0` and not `m_capFree`); PASS when the top speed >= 200 u/s and the capped frames are 0. The existing `walk`, `run`
(>= 150) and `charge` stages keep their thresholds (still true at 250).

`server/tf_ghost_test.cpp` `tf_test_ghost speed`: unchanged code; its expected values follow the constant (knife 250, shield 199.15). Add one line:
`sv_maxspeed` >= 250 while the match is on.

`TestNavSourcePriority` keeps passing (no change).

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `scripts\run.bat` 1600x900, no mouse capture)

1. Self-tests (`tf_ghost_selftest`, `tf_bot_selftest`, `tf_weapons_selftest`) PASS; `tf_test_ghost speed` and `tf_test_ghost view` PASS;
   `tf_test_ghostrebel ... fleerun` PASS.
2. `tf_dev_speed_log 0.5` on de_dust2_cz, `tf_mode ghost`: `TFSPEEDLOG ... ghost=1` top v about 250 (knife) and about 199 (shield, given with
   `tf_test_give`); a ghost walking at 68.75 and crouching at about 54 with no footstep line; a Special Force player at 147.5.
3. Opacity: `tf_ghost_clientdump` on a Special Force client shows renderamt 26 for a ghost at full run and 22 with the shield.
4. Prediction: `cl_showerror 1` on the listen host and a second client, the ghost running, stopping, turning, jumping and crouching: no prediction
   error lines; screenshots.
5. `sv_maxspeed 200` set before the match: `TFGHOST maxspeed raised from=200 to=250` and the measured run is 250.
6. Jumps: running jumps at 250 along the obvious edges of de_dust2_cz and the as_ / cs_ map used (roof edges, crates, the outer walls); the clip
   brushes hold (screenshots); report any exit found instead of fixing it here.
7. Match: the P15cf.10 `cf10_b.cfg` set-up unchanged (de_dust2_cz, human Special Force host with `god` / `notarget`, 4 normal + 2 hard Rebel
   bots, 3 easy Special Force bots, 4 rounds). Count, with one scratch script (in `.tools`, not committed) applied to **both** logs with the same
   definitions: flees (`ghost-flee ... spot=<n>` with n >= 0), no-spot lines, arrivals (`arrived`), unreachable drops, resumes
   (`ghost-resume`), deaths while fleeing (new log: `died state=fleeing`; old log: a flee with no `arrived` / `unreachable` / `ghost-resume` of
   that slot before the slot's next death or round line), `TFBOT stuck` lines per Rebel-bot minute; side by side in the evidence. Pass mark: a
   higher share of flees that reach the spot than `run-b-match.log`; if not, report why (no tuning of other rules). The log also shows
   `ghost-move ... mode=run why=flee` for each flee.
8. Real-build smoke run: quiet `engine.log`, no `Host_Error`, a multiplayer Ghost load with bots; a single-player map load (unchanged).

## Done when

The fork PR (`tf/p15cf11-ghost-run-250`) merges with every self-test and in-game test passing in the test build, both builds compile, tag
`tf-base-338`; the hl PR bumps the gitlink and carries CLAUDE.md, the three agent wiring blocks, the plan files (goal / features / architecture
P15cf sections, this task folder) and the evidence; the measured speeds, opacity, prediction and flee counts above are shown.
