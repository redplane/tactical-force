# P15bc.2: bots roam the map in team deathmatch, free-for-all and classic: architecture design

- **Task:** `p15bc2-bot-deathmatch-roaming/`. Feature **F15bc.2** (human 2026-12-15; goal Q11-Q16).
- **Depends on:** none in P15bc. Builds on P15o phase A / B (roam pick, memory), P15bb.2 (hit answer), P15bb.5 (spacing), P15bb.6 (carriers), P15bb.7
  (shield cover), all done at tf-base-231. Independent of P15bc.1 (see 8 for the shared files).
- **Branches:** fork `tf/p15bc2-bot-deathmatch-roaming` from the latest `tf-base-N` (tf-base-231 today); hl `features/p15bc2-bot-deathmatch-roaming`.
- **Status: READY.** No existing test changes.
- **Author:** architect agent, 2026-12-15. No production code.

## 0. Root cause, confirmed in the code (tf-base-231)

The product-owner's reading is right, and the code shows it is stronger than "every 4 s":

1. **Every tick the bot is told where every enemy is.** `tf_bot_perception.cpp` line 441 notes the nearest 8 living hostile players as `KnowSource::Server`
   entries (Q-B12), with `time = now`. The memory keeps one entry per enemy entity (`Memory::Note`), so this note also overwrites that enemy's `LastSeen`
   entry once the sighting is 0.25 s old.
2. **The news-hunt takes a Server entry when the bot has no role.** `tf_bot_brain.cpp` line 285: with no FightEnemy and no HuntEnemy task, `m_mem.Best( now )`
   is read and a HuntEnemy task is pushed when `best->src != Seen && ( best->src != Server || m_role == Role::None ) && best->time > m_huntDoneAt &&
   now - m_huntDoneAt > 4 s` (2 s for a shield carrier, P15bb.6 D6). In team deathmatch, free-for-all and classic `MissionStep` sets `Role::None`
   (`tf_bot_mission_run.cpp` line 134: no mission), so Server entries qualify. `Memory::Best` returns "the newest other entry", and Server entries are
   re-noted every tick, so they are always the newest: a heard shot (noted once) loses to them. In practice every hunt is a Server hunt.
3. **The hunt homes in.** `HuntStep` (`tf_bot_brain.cpp` line 739) refreshes `m_huntPos` from the hunted enemy's Server entry and pushes `m_huntUntil` to
   now + 2 s every tick while that entry is fresh, so the hunt only ends when the bot reaches him: it walks the shortest path to the enemy and meets him.
4. **The roam pick is real but starved.** `PickGoal` / `PickRoamNode` (`tf_bot.cpp` line 231, `tf_bot_goals.cpp`) runs only while the Normal task is current,
   i.e. in the 4 s gap after a hunt ends; the next Server hunt (desire above Normal) then takes over again.

Side paths checked: `CoverStep` (`tf_bot_brain.cpp` line 765) picks a cover node away from `m_mem.Best( now )`, which can be a Server entry; the pre-aim
(perception line 443) turns the view toward the nearest Server enemy (view only, out of scope); spacing, shield cover, grenades and retreat already ignore
Server entries; the mission Hunt role exists only in mission modes.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Which modes | Pure `tf_bot::RoamsFreely( tf_game_mode::Mode )`: true for TeamDeathmatch, FreeForAll and Classic; false for BombDefuse, Elimination and VipAssassination. The server reads it through `tf_bot_roam_server::Active()` (the active mode; in the test build also `tf_dev_bot_roam_legacy 0`, D9). Every change below is gated by it; the mission modes run today's code paths unchanged. | Q13; AC6. |
| D2 | No Server-driven walk | In roam modes: (a) the news-hunt reads `m_mem.Best( now, false )` (a new overload that skips Server entries) and qualifies through pure `NewsStartsHunt( src, roleNone, roam )` (false for Seen; false for Server when `roam`; today's rule otherwise). (b) `HuntStep` follows the hunted enemy's live position only from a fresh Seen entry, never from a Server entry (pure `HuntFollows( src, roam )`), so a hunt ends at its spot or at `m_huntUntil` (10 s after losing a target, 8 s for news, as today). (c) `CoverStep` reads `m_mem.Best( now, false )`. The memory still holds Server entries (the pre-aim, the spacing and the ammo rules read them as today). | Q11, AC3. Server knowledge stays a lenient-bot feature (P15o Q-B12) but no longer chooses a destination or route in these modes. |
| D3 | What still interrupts roaming | Unchanged: a Seen enemy (FightEnemy), a hit (P15bb.2 AnswerHit and the Hit entry), a heard shot or footstep (Heard), a teammate's report (Team / Radar), the last sighting of a lost target (the 10 s hunt to its last seen position). The news re-arm stays 4 s (2 s for a shield carrier: in these modes "leading the push" means it answers news first, Q15). When the task stack falls back to Normal, `RunAlive` already sets `NeedGoal` (tf_bot.cpp line 178), so the bot picks a new random destination. | Q12; AC4, AC5. |
| D4 | The destination pick | Pure `PickRoamNodeSpread( c, n, current, personality, roll, taken, nTaken, out )`: the personality weights of `PickRoamNode` (unchanged), over passes that relax in this order: 1 far (>= `kRoamMinDist` 512 u) and spread (>= `kRoamSpreadDist` 768 u from every taken destination); 2 far and half-spread (>= 384 u); 3 any node but the current one and spread; 4 any but the current and half-spread; 5 far; 6 any but the current. The first pass with a candidate wins. `out` (optional) gets the pass used and the distance from the pick to the nearest taken destination (the evidence). With `nTaken == 0` the result equals `PickRoamNode` for the same roll. `RoamCandidate` gains `Vec3 pos` (the node's floor; `tf_bot_nav::Gather` fills it). | Q11; AC1, AC2, AC7; edge "small map": the 13 m rule relaxes, the spread is kept when possible. |
| D5 | Whose destinations are "taken" | Server `tf_bot_roam_server::TakenFor( self, out, max )`: the roam destination (`CTfBot::RoamGoal()`: `m_goalNode` while the current task is Normal and the roam state is Walking or Pausing; -1 otherwise) of every other living, non-kicking bot of the same group (its team in team deathmatch; every bot in free-for-all and classic). Hunting, fighting and following bots have no roam destination. A destination stays taken until the bot picks its next one or dies. | Q11 "away from each other's destinations"; AC2; edge "a single bot roams alone" (nothing taken). |
| D6 | When the spread pick is used | `CTfBot::PickGoal`: in roam modes it gathers the taken destinations and calls `PickRoamNodeSpread`; in every other mode it calls `PickRoamNode` as today. The chosen destination is kept until arrival, a failed plan or a stuck re-plan (the existing `HandleStuck` / `Failed` paths); another bot's later pick never moves it, so two bots cannot swap back and forth. | Edge "no oscillation". |
| D7 | Followers, carriers, spacing | Unchanged code: a P15bb.7 follower runs its FollowShield task (it has no roam destination, D5); a shield carrier roams like any bot and keeps the P15ba.8 posture (raised while moving); P15bb.5 spacing runs inside its own window (fights, fresh news), never on Server entries. | Q15; AC5. |
| D8 | Difficulty, personality, no waypoints | Difficulty is not an input of the pick. Personality: the existing weights (Rusher goal 3 camp 1, Careful camp 3 goal 1) and `PauseTime` on arrival. No waypoints: `RunHold` as today. | Q14, Q16; AC7. |
| D9 | The baseline switch | Test build only: cvar `tf_dev_bot_roam_legacy` (default 0). 1 makes `tf_bot_roam_server::Active()` false, so the same build plays today's behaviour; the evidence baseline and the new behaviour then use the same build and the same metric code. | The evidence compares with "today's behaviour". |
| D10 | Logs | Test build, `tf_bot_debug 1` or more (the gate of the existing `task=roam` line; `BotDebug()` is 0 in the real game): `TFBOT roam slot=<n> goal=<node> dist=<u> pass=<1-6> taken=<k> nearest-taken=<u>`. Test build counters for the evidence (5.2) via hooks under `#ifdef TF_DEV_TESTS`: every news-hunt start with its source, every Server-follow tick in `HuntStep`, every roam pick with its `nearest-taken`. | Evidence without log spam in the real game. |

Single-player: bots are multiplayer only (the agreed SP/MP exception); single-player NPCs and human players are not touched.

## 2. Database / API / network / environment

None. No real-game cvar (roaming is the rule of these modes). Test build: `tf_dev_bot_roam_legacy` (D9) and the command of 5.2. No version change.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_roam.{h,cpp}` (new, pure, both DLLs)

```cpp
#include "tf_bot_types.h"
#include "tf_bot_goals.h"
#include "tf_game_mode.h"
namespace tf_bot
{
constexpr float kRoamSpreadDist = 768.0f;		// D4: a destination this far from every teammate's destination is "spread" (half of it in passes 2 and 4)
bool RoamsFreely( tf_game_mode::Mode m );		// D1: TeamDeathmatch, FreeForAll, Classic
bool NewsStartsHunt( KnowSource src, bool roleNone, bool roam );	// D2 a: Seen -> false; Server -> roleNone && !roam; any other source -> true
bool HuntFollows( KnowSource src, bool roam );		// D2 b: Seen -> true; Server -> !roam; any other -> false
struct RoamPickInfo { int pass; float nearestTaken; };	// pass 1..6 (0 = none), nearestTaken: 1e9 when nothing is taken
int PickRoamNodeSpread( const RoamCandidate *c, int n, int current, Personality p, float roll,
	const Vec3 *taken, int nTaken, RoamPickInfo *out = nullptr );	// D4; -1 when no node but the current one exists
}
```

### 3.2 Existing pure code

- `game_shared/bot/tf_bot_goals.h`: `struct RoamCandidate { int node; float dist; bool goalFlag, campFlag; Vec3 pos = {}; };` (trailing member with a default:
  the existing four-value initialisers keep compiling; `PickRoamNode` ignores `pos`).
- `game_shared/bot/tf_bot_knowledge.{h,cpp}`: `const Entry *Best( float now, bool includeServer ) const;` (as `Best( now )`, but a Server entry is never the
  "other" pick when `includeServer` is false); `Best( float now )` keeps its behaviour (it calls the overload with true).

### 3.3 Server

- `server/bot/tf_bot_roam_run.cpp` (new) and `server/bot/tf_bot_roam_run.h` (new), namespace `tf_bot_roam_server`:
  `bool Active( void );` (D1 + D9), `int TakenFor( const CBasePlayer *self, tf_bot::Vec3 *out, int max );` (D5),
  `void RegisterCvars( void );` (the test cvar, test build only).
- `server/bot/tf_bot.h` / `tf_bot.cpp`: `int RoamGoal( void ) const;` (D5); `PickGoal` branches (D6) and logs D10.
- `server/bot/tf_bot_nav.cpp`: `Gather` fills `pos` from the node's floor.
- `server/bot/tf_bot_brain.cpp`: the news-hunt (line 282-291) uses `Best( now, !roam )` and `NewsStartsHunt`; `HuntStep` (line 739) uses `HuntFollows`;
  `CoverStep` (line 765) uses `Best( now, !roam )`. With `roam` false each line computes exactly what it does today.
- `server/bot/tf_bot_manager.cpp`: `tf_bot_roam_server::RegisterCvars()` and the test command registration in `RegisterCvars`; the test-frame call
  `TF_Bot_RoamTestFrame( gpGlobals->time )` in `Frame` next to `TF_Bot_SpacingStatsFrame` (test build).
- `server/bot/tf_bot_roam_test.cpp` (new, `#ifdef TF_DEV_TESTS`): the command of 5.2 and the counters' hooks.

### 3.4 Docs

`TACTICAL_FORCE.md`: a new section "Bots roam the map in the respawn modes (P15bc.2, F15bc.2)" after "Bots keep apart (P15bb.5)": D1-D10, the log, the
test-build cvar and command. In "Bot shield carriers (P15bb.6)" the D6 sentence "A carrier re-arms its news-hunt every 2 s" gains "(in team deathmatch,
free-for-all and classic a news-hunt never starts from the Server source: P15bc.2)". The P15o knowledge text on the Server source (Q-B12) gains the same
note.

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_roam.h`, `game_shared/bot/tf_bot_roam.cpp` (new) | 3.1 |
| fork | `game_shared/bot/tf_bot_goals.h`, `game_shared/bot/tf_bot_knowledge.h`, `game_shared/bot/tf_bot_knowledge.cpp` | 3.2 |
| fork | `server/bot/tf_bot_roam_run.h`, `server/bot/tf_bot_roam_run.cpp`, `server/bot/tf_bot_roam_test.cpp` (new) | 3.3 |
| fork | `server/bot/tf_bot.h`, `server/bot/tf_bot.cpp`, `server/bot/tf_bot_nav.cpp`, `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_manager.cpp` | 3.3 |
| fork | `client/tf_bot_selftest.cpp` | 5.1 (new tests called right after `TestBotGoalsRoam` in the runner) |
| fork | `TACTICAL_FORCE.md` | 3.4 |
| hl | `plans/2026-12-14_2026-12-18/p15bc2-bot-deathmatch-roaming/` | implementation plan, evidence; gitlink bump of `game/primext` |

No CMake change (the bot sources are globbed; re-run the configure step so the new files are picked up). No asset, FGD or weapon data change.

## 5. Tests

### 5.1 Self-tests (`client/tf_bot_selftest.cpp`, test build)

- `TestBotRoamModes`: `RoamsFreely` true for TeamDeathmatch, FreeForAll, Classic; false for BombDefuse, Elimination, VipAssassination.
- `TestBotRoamNews` (independence from unseen enemies): `NewsStartsHunt( Server, true, true )` false, `( Server, true, false )` true, `( Server, false,
  false )` false; Seen -> false in every combination; Heard, Hit, Team, Radar, LastSeen -> true in roam and non-roam. `HuntFollows( Server, true )` false,
  `( Server, false )` true, `( Seen, * )` true, `( Heard, * )` false. `Memory::Best( now, false )`: a memory with a Heard entry at t = 1 and Server entries at
  t = 2 returns the Heard entry (with `true`, and `Best( now )`, the newest Server entry, as today); a memory with only Server entries returns null; a fresh
  Seen entry still wins in both.
- `TestBotRoamSpread`: with no taken destination `PickRoamNodeSpread` equals `PickRoamNode` for 100 rolls and the three personalities (AC7: the weights are
  kept); far nodes only (>= 512 u) when one exists (the minimum distance); with a taken destination at node A's position every pick over 100 rolls is
  >= 768 u from A when such a far node exists (`pass == 1`), and `nearestTaken` is reported; when all far nodes are within 768 u of a taken spot the pick
  falls to pass 2, 3 ... in the D4 order (one case each); a map with only near nodes picks any node but the current one (the edge "small map"); only the
  current node -> -1; null / 0 candidates -> -1; NaN and out-of-range rolls clamp as in `PickRoamNode`; the same inputs give the same pick (deterministic);
  the pick takes no enemy input (the contract has none: the self-test documents this with a note).
- Unchanged and passing: `TestBotGoalsRoam`, the memory self-tests, the spacing, cover and shield-carrier self-tests.

### 5.2 `tf_test_botroam <stage>` (server, test build; `TFBOTROAMTEST stage=<s> ... ok|FAIL`)

A tracker sampled once per second over every living bot (no scripted placement: the metrics come from a normal match):

- `start` clears the counters; `stop` prints `TFBOTROAMTEST stage=summary` with:
  - `minutes`, `bot-minutes` (living bot time);
  - `cells` (distinct 256 x 256 u cells, 128 u height bands, visited by any bot) and `cells-per-bot-min` (per life, distinct cells, summed, divided by the
    living bot-minutes);
  - `contacts` (a bot's FightEnemy task starting after at least 5 s without one: its position is recorded), `contact-cells` (distinct 512 u cells of those),
    `contact-top3` (the share of contacts in the 3 most used contact cells), `contact-on-path` (team modes: the share of contacts within 384 u of a node of
    the shortest waypoint path between the Rebel and the Special Force spawn centroids, the spawn points the team mode uses; `-` in the no-team modes);
  - `deaths` and `kpm` (the sum of the `m_iDeaths` increments of every player per minute: every kill and suicide);
  - `server-hunts` (news-hunts started from a Server entry), `server-follows` (HuntStep ticks that followed a Server entry), `hunts-by-src`;
  - `picks` (every roam pick, any mode), `spread-picks` (the picks made by `PickRoamNodeSpread`), `spread-ok` (the share of picks, in a group with at least 2
    roaming bots, whose destination is >= 768 u from every other roaming bot's destination; the tracker measures it with `TakenFor` for every pick, so the
    legacy baseline has the same number), `pass-hist` (passes 1..6 of the spread picks);
  - `stuck` (a bot whose current task is Normal and roam state Walking moved less than 64 u in 15 s), `ping-pong` (three consecutive destinations of a
    bot with the third within 256 u of the first, over its picks).
- `check <baseline-file>`: reads a summary saved by an earlier `stop` (the baseline, written to `<gamedir>/tf_test/botroam_<name>.txt` by `stop <name>`) and
  prints ok / FAIL per criterion of 5.4 with both values.
- `snap` prints every bot's slot, team, task, roam state, destination node and its distance to the nearest teammate's destination (for screenshots).

### 5.3 Existing tests that must change

None. (`PickRoamNode` and `Memory::Best( now )` keep their behaviour; `RoamCandidate`'s new member has a default.)

### 5.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture, MP)

Common setup: de_dust2_cz, `+maxplayers 12`, 10 bots (`tf_bot_quota 10`, difficulty 1 and a second set at difficulty 3), `tf_dev_bot_shieldcount 0` for the
metric runs (no shield variance), the host noclip and notarget outside the play area (the Server source skips `FL_NOTARGET`, so he draws no one), `sv_cheats 1`.
Each configuration plays **2 matches of 8 minutes**, `tf_test_botroam start` after 30 s of warm-up and `stop <name>` at the end; the two matches are averaged.
Baseline = the same build with `tf_dev_bot_roam_legacy 1` (today's behaviour), saved first.

1. Self-tests green.
2. **Team deathmatch** (`tf_mode tdm`), baseline vs roam. Pass when, roam against baseline:
   - `server-hunts` = 0 and `server-follows` = 0 (baseline: both above 0, which shows the cause);
   - `cells-per-bot-min` >= 1.3 x baseline and `cells` >= 1.15 x baseline ("clearly more distinct places");
   - `contact-cells` >= 1.3 x baseline and `contact-on-path` at least 10 points below the baseline or under 25 % (first contacts spread, not on the spawn line);
   - `kpm` >= 0.5 x baseline (fights still happen);
   - `spread-ok` >= 70 %; `stuck` per 100 bot-minutes no higher than the baseline + 1; `ping-pong` <= 5 % of picks.
3. **Free-for-all** (`tf_mode ffa`), 8 bots, same two configurations: the same criteria without `contact-on-path` (no teams; `contact-top3` is reported).
4. **Classic** (`tf_mode classic`), 1 match of 5 minutes: `server-hunts` = 0, `kpm` > 0, no `Host_Error` (classic shares the free-for-all path).
5. **Behaviour checks, team deathmatch, live:** `snap` 20 s after the map start shows bots of a team with destinations spread (screenshot from above with
   `tf_bot_debug 2` path drawing); a shield carrier (`tf_dev_bot_shieldcount 1`) roams with the shield raised and a hard follower (P15bb.7) stays behind it
   (`TFBOT follow` lines, no `roam` pick by the follower while it follows); a hit bot answers (`TFBOT hit-react` / `hit-answer` lines, P15bb.2).
6. **Mission modes unchanged:** a 5-round de_dust2_cz bomb-defuse match with `tf_test_botroam start/stop`: `server-hunts` above 0 is allowed (today's rule), `spread-picks` = 0
   (the spread pick is not used), plants and defuses happen; as_oilrig 2 rounds: the P15bb.4 split lines as before.
7. **No waypoints:** a map without a waypoint file in `tf_mode tdm`: `TFBOT nav=none`, the bots hold, no crash.
8. **Real-build smoke:** MP de_dust2_cz `tf_mode tdm` with 8 bots for 3 minutes and `tf_mode ffa` for 2 minutes, kills happen, no `Host_Error`; MP
   de_dust2_cz bomb defuse 2 rounds; SP fy_dust_c11 loads.

The thresholds compare averages of two matches each; if one criterion misses narrowly, a third match per configuration is played and all are averaged
before a FAIL is reported (the numbers go into the evidence either way; thresholds are not changed without the human).

## 6. Risks

- Fewer meetings: roaming bots spread out, so fights are rarer than with the homing hunt. The `kpm` criterion (at least half) bounds it; if it fails, the
  human decides (for example a shorter pause, or a soft pull toward heard fights), never a silent return of the Server hunt.
- Bots lose their "lenient" sense of where enemies are for movement in these modes; the pre-aim (view) keeps using it, so a bot that turns a corner still
  looks the right way. That is the human's "the mission is to kill, run randomly".
- de_dust2_cz spawn areas have few exits: bots leaving the same spawn may share the first corridor even with spread destinations; the spread is measured on
  destinations (AC2), not on the first metres.
- Evidence flakiness: the metrics come from normal matches (no scripted stages); two matches per configuration and the third-match rule reduce noise.

## 7. Done when

5.1 self-tests pass; the 5.4 summaries (baseline and roam, both modes) meet the criteria and are saved in the evidence folder with the `snap` screenshots;
x64 test and real builds succeed; the real-build smoke run is clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and
evidence; TACTICAL_FORCE.md updated.

## 8. Files shared with P15bc.1

`client/tf_bot_selftest.cpp` (different tests and runner lines), `TACTICAL_FORCE.md` (a new section here; P15bc.1 edits the P15bb.6 section, this task one
sentence of it: the D6 line, which P15bc.1 does not change), `server/bot/tf_bot_manager.cpp` (this task: registration and one test-frame call; P15bc.1: the
shield-count code and a 1 s check in `Frame`, a few lines apart). The two tasks can run in parallel; the one merged second rebases on the first's tag.

### Evidence thresholds thresholds: human decision (2026-12-15)
Measured on de_dust2_cz, 3 matches of 8 min per configuration (see `implementation-plan.md`, "Implementation result"). **Accepted by the human
2026-12-15:** cells-per-bot-min (the 1.3x target of `architecture-design.md` 5.4; measured 0.93x in team deathmatch and 0.94x in free-for-all: roaming bots pause on arrival, the baseline
hunters run straight lines, so the cells crossed per minute do not rise; the distinct places visited do: 1.95x) and the free-for-all contact-cells (1.3x target, measured 1.16x:
free-for-all first contacts were already spread over the map). The stuck criterion stays; a stuck fix was added (drop a roam destination after 3 stuck re-plans or 8 s without progress).
