# P15cf.1: Rebels fetch a dropped bomb, Special Force guard it: architecture design

- **Task:** P15cf.1 (`plans/2026-12-21_2026-12-25/p15cf1-dropped-bomb-fetch-and-guard/`), feature F15cf.1. A bug fix plus a new Special Force behaviour.
- **Depends on:** none. First in the human's order. P15cf.10 builds on it (the ghost carrier and fetcher).
- **Branches:** fork `tf/p15cf1-dropped-bomb-fetch-and-guard` from the latest `tf-base-N` (tf-base-327 at writing); hl
  `features/p15cf1-dropped-bomb-fetch-and-guard`.
- **Status: ready.** No existing self-test changes; no open question.
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

When the C4 is dropped, every Rebel bot knows the spot at once and one of them fetches it while the others go with him (never to a site without the
bomb); human Rebels get a HUD text and the minimap marker; once a Special Force player (bot or human) has seen the dropped bomb, up to 2 Special
Force bots (1 when the team has 3 players or fewer) guard it from cover until it is picked up or the round ends.

## Findings (code)

- The fetch exists (R2): `tf_bot_team::Update` (2 Hz) picks `g.fetcher`, the Rebel bot with the shortest **path** to the bomb
  (`server/bot/tf_bot_team.cpp:449-468`, hysteresis `tf_bot::ShouldFetch`), and `tf_bot::Decide` gives the fetcher `Role::Fetch` /
  `TaskId::PickupItem`, every other Rebel `Role::Escort` toward the **plan site** (`game_shared/bot/tf_bot_mission.cpp:98-106`).
- `PathDist` (`tf_bot_team.cpp:132-144`) returns -1 for anything but `SearchResult::Found`, including `Busy` (the per-frame search budget, which
  the same Update spends on the plan sites and the zones). With every distance -1, `best` stays -1, `g.fetcher` is 0 and every Rebel bot escorts to the
  site without the bomb: the human's report. A bomb lying off the graph (`NearestReachableNode` < 0) has the same effect. This is the most likely
  cause; the developer confirms it first with the repro (D1.9).
- Every bot already knows the bomb, carried, dropped or planted, with its position (Q-B12, `server/bot/tf_bot_perception.cpp:492-512`). Rebel
  bots therefore already "know at once"; the Special Force bots also know, which the description now forbids until a Special Force player saw it.
- `tf_bomb_vis::SpecialForceSees( Kind::Dropped )` (`server/tf_bomb_vis.h`) already answers "a living Special Force player sees it" (the radar
  spotting test, bots and humans alike), recomputed every 0.1 s.
- The minimap already shows a dropped bomb to every living Rebel (`tf_bomb_rules::RadarBombFlags`, `game_shared/tf_bomb_rules.cpp:213-224`, sent by
  `server/tf_radar.cpp:408-412`) and never to a Special Force client that may not know it (`tf_bomb_vis::AllowsClient`). No HUD text exists.
- The Special Force roles come from `DecideBase` (Defend / Hunt before the plant); `Role::Guard` is the Rebels' planted-bomb guard. Camp spots are
  claimed with `tf_bot_team::ClaimCamp`.
- The nav-mesh spot classifier `tf_navmesh_spots::Classify` (`game_shared/nav/tf_navmesh_spots.h`) already defines "cover" from 8 eye-height traces:
  at least 4 directions blocked within 128 u, two of them adjacent.

## Decisions

| # | Decision |
|---|---|
| D1.1 | **The drop event** is one server module, `tf_bomb_drop` (new), driven every frame from `CBombDefuseMode::Think` right after `tf_bomb_vis::Update` (`server/gamerules/tf_mode.cpp:164-168`; bomb defuse only, so Default and Ghost both get it). It watches `tf_bomb_vis::Current`: a transition to `Kind::Dropped` (or a dropped bomb whose entity changed, or that moved more than `kDropMovedU` 64 u) starts a new **drop** (`seq` + 1, position, time). A transition to Carried / Planted or the round reset ends it. Log `TFBOMBDROP drop seq=<n> pos=<x y z> by=<carrier index or 0>` and `TFBOMBDROP end seq=<n> why=picked-up|planted|round-reset|gave-up`. |
| D1.2 | **Rebel humans:** at a new drop every client on the Rebel team (alive or dead) gets the centre text "The bomb has been dropped!" (`ClientPrint HUD_PRINTCENTER`, team only, never to Special Force or no-team clients). The minimap marker is the existing P15i dropped-bomb entry (Rebel clients only, removed when it is carried or planted); no new radar code. A dead Rebel sees the text; his minimap follows the existing spectating rules. |
| D1.3 | **Rebel bots know at once** (unchanged Q-B12 path for Rebels). **Fetcher choice** (`tf_bot_team::Update`): path distance as today, but a `Busy` search keeps the last fetcher (never clears it), and when no Rebel bot has a path distance the straight-line nearest living Rebel bot is the fetcher (`source=straight`). The fetcher is chosen whenever the bomb is dropped, a Rebel bot is alive and the drop is not given up (D1.5). Log `TFBOMBDROP fetch seq= fetcher= dist= source=path|straight|kept`. |
| D1.4 | **The other Rebel bots go with the bomb:** while the bomb lies dropped (not given up), a non-fetcher Rebel bot gets `Role::Escort` with the new `Order::toBomb = true`: its move target is the drop spot (stop within `kEscortBombRadius` 400 u), not the plan site. After the pick-up they return to their normal roles (the carrier plans as today). A human Rebel who picks it up first ends the drop (D1.1), so the bots stop. |
| D1.5 | **Unreachable bomb:** the fetch is given up when (a) no living Rebel bot has a path and the bomb has no reachable node within 64 u (`NearestReachableNode` fails), or (b) the fetcher's path distance did not shrink by `kFetchProgressU` 64 u for `kFetchNoProgressSeconds` 10 s, or (c) `kFetchMaxSeconds` 45 s passed since the drop. Given up = the drop stays known but no fetcher and no `toBomb` escort until the bomb moves (a new drop) or is picked up; the Rebels play their normal roles (the round ends by time or elimination). Reason: 10 s is about 37 m of walking with no progress (stuck), 45 s is far longer than any reachable fetch on a de_ map at 3.75 m/s. |
| D1.6 | **Special Force knowledge of the dropped bomb:** `tf_bomb_drop` latches `sfKnows` for the current drop the first frame `tf_bomb_vis::SpecialForceSees( Kind::Dropped )` is true (a Special Force bot or human with line of sight: decisions 11, 12). Until then the perception gives a Special Force bot `NoteBomb( Dropped, nullptr, false, now )` (kind known, no position, the same as a human SF who hears nothing); after it, the position. The latch ends with the drop. Carried and planted bombs keep Q-B12 (out of scope). Log `TFBOMBDROP seen seq= by=<index> team=sf`. |
| D1.7 | **Guards:** `tf_bot::DropGuardCount( sfTeamPlayers )` = 1 when the Special Force team (humans + bots, alive) has 3 or fewer, else 2, never more than the living Special Force bots. `tf_bot_team::Update` picks them while `sfKnows`: the Special Force bots nearest to the bomb by path (straight line when the path search is busy), sticky like the fetcher (`kGuardHysteresis` 0.75); a dead guard is replaced at the next update while the count allows. A new `Role::DropGuard` (appended to `tf_bot::Role`) with `TaskId::Camp` at the guard spot; the other Special Force bots keep Defend / Hunt as today. Ends (role back to normal) when the drop ends. |
| D1.8 | **Guard spot:** among graph nodes within `kGuardSearchU` 1180 u (30 m) of the bomb and at least `kGuardMinU` 256 u from it, with a clear eye-height trace to the bomb (64 u above its origin), score with `tf_bot::GuardSpotScore`: cover (the `tf_navmesh_spots::Classify` rule on 8 eye traces of 128 u, or the pwf `kNodeCamp` flag) +100; distance closeness to `kGuardIdealU` 600 u (15 m) up to +50; not claimed by a teammate within 128 u (`tf_bot_team::CampNear`) else -1000. At most `kGuardCandidates` 12 nodes are traced per bot per update (trace budget). No node with line of sight: the reachable node nearest the bomb (the description's edge case), logged `cover=0 los=0`. The guard faces the bomb while camping and fights normally when a Rebel comes. |
| D1.9 | **Repro first:** before changing the pick, the developer reproduces the report (de_dust2_cz, a human carrier killed out of the bots' sight) with a temporary `TFBOMBDROP fetch ... reason=` line and records which branch left `g.fetcher` 0 in the plan. If it is not the busy search, the D1.3 fallback still fixes the symptom; the plan names the real cause. |
| D1.10 | **Round reset:** `tf_bomb_drop::Reset()` from `CBombDefuseMode::OnRoundReset` and the map start clears the drop, the latch, the fetcher, the guards and the give-up state. |

## Database changes / API changes / Environment variables

None (no database, no HTTP API, no new cvar or environment variable). Test-build only: the command `tf_test_bombdrop` (below).

## Contract

```cpp
// server/tf_bomb_drop.h (new)
namespace tf_bomb_drop
{
constexpr float kDropMovedU = 64.0f;
struct Drop { int seq; bool active; Vector pos; float since; bool sfKnows; int seenBy; bool gaveUp; };
void Reset( void );				// map start and every round reset
void Think( void );				// CBombDefuseMode::Think: drop / end detection, the Rebel text, the SF latch
const Drop &Current( void );			// active false when the bomb is not lying on the ground
bool SpecialForceKnows( void );			// active && sfKnows
void GiveUp( const char *why );			// tf_bot_team: the fetch is abandoned until the bomb moves or is picked up
}

// game_shared/bot/tf_bot_dropped_bomb.h (new, pure, both DLLs)
namespace tf_bot
{
constexpr float kFetchProgressU = 64.0f, kFetchNoProgressSeconds = 10.0f, kFetchMaxSeconds = 45.0f, kEscortBombRadius = 400.0f;
constexpr int kDropGuardsSmallTeam = 3, kDropGuardsSmall = 1, kDropGuardsLarge = 2;
constexpr float kGuardHysteresis = 0.75f, kGuardSearchU = 1180.0f, kGuardMinU = 256.0f, kGuardIdealU = 600.0f;
constexpr int kGuardCandidates = 12;
int DropGuardCount( int sfTeamPlayers, int sfLivingBots );	// min( sfTeamPlayers <= 3 ? 1 : 2, sfLivingBots ); 0 when either is <= 0
enum class FetchGiveUp : unsigned char { None = 0, Unreachable, NoProgress, TooLong };
// noPathAnywhere: no Rebel bot has a path and the bomb has no reachable node; bestDistSince: seconds since the fetcher's path distance last shrank by kFetchProgressU
FetchGiveUp ShouldGiveUpFetch( bool noPathAnywhere, float bestDistSince, float sinceDrop );
const char *FetchGiveUpName( FetchGiveUp g );	// "none" "unreachable" "no-progress" "too-long"
// pick the fetcher / guard: dist[i] < 0 = no path; straight[i] the straight-line distance; keep = the index of the current one (-1 none); returns the index, -1 none
int PickNearest( const float *dist, const float *straight, int n, int keep, float hysteresis, bool &usedStraight );
struct GuardSpotIn { bool los; bool cover; float distToBomb; bool claimedNear; };
float GuardSpotScore( const GuardSpotIn &in );	// los false -> -inf (not a candidate); cover +100; + 50 * ( 1 - |dist - kGuardIdealU| / kGuardIdealU ) clamped at 0; claimedNear -1000
}

// game_shared/bot/tf_bot_types.h: Role gains DropGuard (appended after VipEscape); RoleName "drop-guard"
// game_shared/bot/tf_bot_mission.h
struct TeamState { ...; bool iAmDropGuard = false; bool dropGivenUp = false; };	// appended, defaults keep every existing initialiser
struct Order { ...; bool toBomb = false; };					// appended: an Escort that goes to the dropped bomb
// Decide: Rebel, not carrying, c4Dropped && !dropGivenUp && !iAmFetcher -> Escort with toBomb = true (site -1);
//         Special Force before the plant, iAmDropGuard && knownBomb == Dropped && bombPosKnown -> Role::DropGuard, TaskId::Camp, desire kDropGuardDesire 82
// server/bot/tf_bot_team.h
bool IsDropGuard( int idx );
bool DropGivenUp( void );
```

## Files to create / change (fork)

- New: `server/tf_bomb_drop.{h,cpp}`, `game_shared/bot/tf_bot_dropped_bomb.{h,cpp}` (globbed into both DLLs).
- `server/CMakeLists.txt`: `tf_bomb_drop.cpp`.
- `server/gamerules/tf_mode.cpp`: `CBombDefuseMode::Think` calls `tf_bomb_drop::Think`; `OnRoundReset` and the constructor call `Reset`.
- `server/bot/tf_bot_team.{h,cpp}`: fetcher pick (D1.3), give-up (D1.5), guards (D1.7), `IsDropGuard`, `DropGivenUp`, the `TFBOMBDROP` lines.
- `server/bot/tf_bot_perception.cpp`: the Special Force dropped-bomb gate (D1.6).
- `server/bot/tf_bot_mission_run.cpp`: `TeamState` fields, the `toBomb` escort target, the DropGuard camp spot (D1.8) and its facing.
- `game_shared/bot/tf_bot_mission.{h,cpp}`, `tf_bot_types.h` (+ `RoleName`): D1.4, D1.7.
- New `server/bot/tf_bot_bombdrop_test.cpp` (globbed by `server/CMakeLists.txt:175`): `tf_test_bombdrop`, whole file inside `#ifdef TF_DEV_TESTS`.
- `client/tf_bot_selftest.cpp`: the pure tests below.
- `game/primext/TACTICAL_FORCE.md`: the dropped-bomb section (fetch, escort, give-up, guards, the SF knowledge rule).
- hl: gitlink bump, this plan's `implementation-plan.md`, evidence.

## Tests to define

Client self-test `tf_bot_selftest` (pure, new functions in `client/tf_bot_selftest.cpp`):
- `TestDropGuardCount`: (1 SF player, 1 bot) 1; (3, 3) 1; (4, 4) 2; (8, 1) 1 (bots cap); (5, 0) 0; (0, 2) 0; (-1, 2) 0.
- `TestFetchGiveUp`: unreachable -> Unreachable at any time; progress 9.9 s -> None; 10.0 s -> NoProgress; since drop 44.9 / 45 -> None / TooLong;
  NaN inputs -> None (never a give-up from bad data); names.
- `TestPickNearest`: path distances pick the shortest; a keep within hysteresis is kept, beyond it switches; all paths -1 -> the straight nearest
  and `usedStraight`; n 0 -> -1; NaN straight ignored.
- `TestGuardSpotScore`: no los -> not a candidate; cover beats no cover at the same distance; 600 u beats 300 u and 1100 u; claimed -1000.
- `TestMissionDropEscort`: Rebel non-fetcher with `c4Dropped` -> Escort, `toBomb` true, site -1 (the existing "rebel R2: the others escort" stays
  true); with `dropGivenUp` -> Escort to the plan site, `toBomb` false; fetcher -> Fetch as today; Special Force `iAmDropGuard` with a known dropped
  bomb -> DropGuard / Camp; without position -> today's Defend / Hunt; after the plant -> today's rows.

Server in-game test `tf_test_bombdrop` (test build, de_ map, bots; prints `TFBOMBDROPTEST ok|FAIL ...` and a PASS / FAIL summary):
- `learn`: drop the carrier's C4 with no Rebel bot in sight of it -> within 1 s every living Rebel bot's memory holds `BombKind::Dropped` with the
  position, and exactly one is the fetcher; no Rebel bot has an Escort order to a site.
- `sfknow`: before any Special Force player sees it, no Special Force bot holds the position; teleport a Special Force bot in sight -> every Special
  Force bot holds it within 0.5 s; a human Special Force in sight (second client or `tf_test_*` dummy) -> the same.
- `guards`: Special Force with 3 players -> 1 DropGuard; 4+ -> 2; kill a guard -> replaced within 1 s; pick-up -> roles back.
- `giveup`: place the C4 off the graph -> `TFBOMBDROP end ... why=gave-up` reason unreachable, no fetcher, Rebels back to the plan.
- `reset`: a round restart clears the drop, the latch, the guards.

Existing tests that must change: none. `TestNavSourcePriority` keeps passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

1. The repro on de_dust2_cz (a map with a `.pwf`), `+maxplayers 8`, bots on both teams, the human the carrier, killed out of the Rebel bots' sight:
   log `TFBOMBDROP drop`, `fetch ... source=`, the fetcher's `TFBOT mission ... role=fetch`, the pick-up, the others' escort; screenshots of a Rebel
   bot walking to and picking up the bomb.
2. The human Rebel's centre text and minimap marker (screenshot); a Special Force second client never gets the text or the marker (its log).
3. `TFBOMBDROP seen ... team=sf`, then 1 or 2 `role=drop-guard` bots in cover with line of sight (screenshot from behind the guard).
4. The self-test and `tf_test_bombdrop` PASS lines; single-player smoke (no change); real-build smoke run (quiet `engine.log`, no Host_Error).

## Done when

The self-tests and `tf_test_bombdrop` pass; the repro shows the fetch, the escort, the guards and the human cue; x64 real and test builds are clean;
the real-build and single-player smoke runs are clean; `TACTICAL_FORCE.md` documents the rules.
