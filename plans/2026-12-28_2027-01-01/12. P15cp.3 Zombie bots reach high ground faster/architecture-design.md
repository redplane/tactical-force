# P15cp.3: Zombie bots reach high ground faster and more often: architecture design

- **Task:** `12. P15cp.3 Zombie bots reach high ground faster` (the human's item 3, 2026-12-28; reference case cs_italy_cz west balcony).
- **Depends on:** P15cp.2 (removes the stalk walk and the hit stop, two of the causes below), P15cp.4 (the shove strength the trials run with).
  Fork `tf/p15cp3-zombie-high-ground` from P15cp.4's tag (or the later of P15cp.2 / P15cp.4); hl `features/p15cp3-zombie-high-ground`.
- **Status: ready (after P15cp.2 and P15cp.4 are merged). Approved by the human 2026-12-28** ("About the rest, I approve"), Q3.1 = (b): no
  shove while a zombie is in the air on a climb or on a narrow climb ledge, for human zombie players too. No existing test changes.
- **Author:** architect agent, 2026-12-28. Code read at fork `ad1cd0b1` (`tf-base-416`). No production code.

## Goal

Zombie bots get up to a human on high ground (the cs_italy_cz balcony first) quickly and in almost every try, also while he shoots them.

## What exists

The balcony route is in the patched `cs_italy_cz.pwf` (italy-balcony-waypoints: kerb -> barrel (crouch-jump, rise 61) -> 4 u facade moulding
(jump, 41) -> deck lip (crouch-jump from a standstill, 50) -> over the railing). The earlier trials (`tf_test_zreach`) reached the deck spots in
13 of 14 runs, **but with the human frozen and not shooting**, so none of the in-game pressures below were measured.

## Root causes (found in the code; their share is measured in step 1)

| # | Where | Why the climb is slow or abandoned |
|---|---|---|
| R3.1 | `ZombieMove` Stalk (P15ci.6) | The zombie walks (68.75 u/s, odd slots crouched) whenever any human is within 20 m **straight line**: a zombie under the balcony is within 20 m of the human above for the **whole** route round the barrel, so it walks the climb. Crouched slots also press duck on the jump links. **Fixed by P15cp.2 D2.3.** |
| R3.2 | `ReactTick` / `AnswerHit` / `SeekCover` | A human on the balcony shoots down; the railing and the angle keep him unseen; the zombie stops to turn, then runs to cover. **Fixed by P15cp.2 D2.5.** |
| R3.3 | `tf_bot_climb_run.cpp` giveup, `tf_bot.cpp` stuck, `tf_bot_reroute_run.cpp` no-progress | **One failure cuts the only route for a long time.** A failed climb (3 tries, `kClimbTries`, or 12 s on the link) blacklists the link for the bot for **60 s** (`kAvoidLinkS`); a stuck report blacklists it for **30 s**; 8 s without progress blacklists every link in the window **for the rest of the round** (`kRoundAvoid`). The balcony has one route: with the link avoided the human is "not reachable" and the zombie goes elsewhere or (before P15cp.2) crouch-waits. Shots, shoves and the crowd on the 4 u moulding make these failures frequent. |
| R3.4 | `tf_nav_climb::Learn().AddTry` (P15ci.5d) | **Failures under fire teach the map that the route is bad.** Every zombie try is fed to the per-map climb learning that the human bots also use; enough failed tries push the link's success below `kCloseP` 0.15 and close it for `kReopenS` 180 s. A zombie knocked off by a shot is not evidence that the link is hard. |
| R3.5 | `tf_zombie_server::Shove` (P15ci.8) | A shot from above shoves the zombie horizontally away from the shooter: off the 4 u moulding or the barrel top, or out of a crouch-jump in the air (the stagger also cuts the run-up to a fifth, 0.25 s with P15cp.4). P15cp.4 makes the shove stronger. **Fixed by D3.4 (Q3.1 = b).** |
| R3.6 | `tf_bot.cpp` crouch-jump approach | The last 120 u of a crouch-jump link are walked at 90 u/s (`kLedgeApproachSpeed`) and the deck lip needs 1-3 tries; with 4 zombies queued on the moulding they block each other (the earlier trials: "a crowd of four zombies on a 4 u ledge is not 100 %"). Measured in step 1; no change unless the numbers show it dominates (then a follow-up, see D3.5). |

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Step 1, measure first.** `tf_test_zreach run` gains a `holder` argument: `holder=bot` puts a godded **human bot** (not the frozen host) on the spot, holding it and shooting normally (real shots, shoves, `AnswerHit` triggers), as in a match. Per trial it logs the time to reach and counts, per zombie: falls off the route (`ClimbStep`'s "below the near floor" end, logged as a new `TFCLIMB fell` line), climb give-ups, stuck and no-progress avoids of a route link, learned closes, shoves while on a jump link or in the air, seconds walking (below 200 u/s outside a climb). Run on spots 0-3 (deck) and 4-13, 10 trials each, before (tf-base-416 legacy switches) and after P15cp.2 / P15cp.4. |
| D3.2 | **Short retry for zombie climbs.** For a zombie bot (`m_za.on`) a failed jump / crouch-jump link (giveup, stuck, no-progress) is avoided for `kZombieClimbRetryS` **3 s** instead of 60 s / 30 s / the round, and never reported map-wide (`ReportStuck`, `ReportNoProgress`). After `kZombieClimbMaxFails` **6** failures of the same link in 60 s, the bot avoids it for 20 s (a real dead end still ends). Walk links keep today's avoids. |
| D3.3 | **Hits do not teach the climb.** A zombie try that fails within 1.0 s after the zombie was hurt or shoved is not counted: no `AddTry` failure, no `tries++`; the log line says `result=<r> under-fire=1 counted=0`. Successful tries are learned as today. |
| D3.4 | **Climb-aware shove (Q3.1 = b, approved).** No shove (and no stagger) while a zombie is (i) **in the air on a climb**: off the ground with his feet risen at least `kClimbAirRiseU` 16 u above where he left the ground within the last 1.0 s (a jump up, not a fall or a run off an edge), or (ii) **on a narrow climb ledge**: on the ground with less than `kNarrowLedgeU` 16 u of floor beside him on one side and a drop of at least `kLedgeDropU` 32 u there (probed by two short hull traces left / right of his facing and one down trace each, 4 Hz per zombie). The hit still hurts, and the interval clock is not started (the next hit on open ground shoves). It is a change to the shared rule (`tf_zombie_server::Shove`), so it applies to every zombie, bot or human player, in a Zombie match; it uses only the player's own movement state, no bot data. Log `TFZOMBIE shove-skip player=<n> why=<air-climb|ledge>`. |
| D3.5 | **Turn-taking on the moulding (deferred).** If step 1 shows more than a third of the failed tries come from zombies blocking each other on a jump link, a follow-up task adds one-at-a-time use of a jump link; not designed now. |
| D3.6 | **Unchanged.** The waypoint files (never edited at run time), `tf_nav_source::Choose` (waypoints always win; nothing added to the graph; `TestNavSourcePriority` passes), the human bots' climb learning from their own tries, every non-zombie bot. |

Single-player / multiplayer: multiplayer only (bots, Zombie match). D3.4 (if chosen) applies to every zombie, bot or human player, in a Zombie match only.

## Draft wording for CLAUDE.md and the agent wiring blocks (applied by the developer in this task's hl PR)

In the P15ci.8 / P15cp.4 Zombie exception sentence (as rewritten by P15cp.4), after "concussion none," insert:

> no shove and no stagger while the zombie is in the air on a climb or stands on a narrow climb ledge (P15cp.3, human 2026-12-28: a shot from a balcony never knocks a climbing zombie off the route; `tf_knockback::ShoveAllowedClimbing`),

## Database changes / API changes / Environment variables

None. No new real-game cvar. `tf_version.h` untouched. The patched waypoint file and its pin are unchanged.

## Contract

```cpp
// game_shared/bot/tf_bot_climb.h (adds; pure)
namespace tf_bot_climb
{
constexpr float kZombieClimbRetryS = 3.0f, kZombieClimbFailWindowS = 60.0f, kZombieClimbLongAvoidS = 20.0f, kUnderFireS = 1.0f;
constexpr int kZombieClimbMaxFails = 6;
// D3.2: seconds a zombie bot avoids a failed link: jump link -> kZombieClimbRetryS, or kZombieClimbLongAvoidS once failsInWindow >= kZombieClimbMaxFails;
// a walk link -> todayS (the caller's existing avoid); NaN / negative todayS -> todayS unchanged
float ZombieLinkAvoidS( bool jumpLink, int failsInWindow, float todayS );
bool ZombieReportsLink( bool jumpLink );			// D3.2: false for a jump / crouch-jump link (no map-wide report)
bool TryCounts( float sinceHurtS, float sinceShoveS );	// D3.3: false when either is within kUnderFireS (NaN counts as long ago)
}

// game_shared/tf_knockback.h (adds; pure)
namespace tf_knockback
{
constexpr float kClimbAirRiseU = 16.0f, kClimbAirWindowS = 1.0f, kNarrowLedgeU = 16.0f, kLedgeDropU = 32.0f;
bool InAirOnClimb( bool onGround, float riseSinceTakeoffU, float sinceTakeoffS );	// !onGround && rise >= kClimbAirRiseU && since <= kClimbAirWindowS; NaN false
bool OnNarrowLedge( bool onGround, float floorBesideU, float dropBesideU );		// onGround && floorBeside < kNarrowLedgeU && drop >= kLedgeDropU; NaN false
bool ShoveAllowedClimbing( bool inAirOnClimb, bool onClimbLedge );			// false when either is true
}

// server: tf_bot_climb_run.cpp (giveup avoid, TryCounts), tf_bot.cpp (stuck avoid, report gate), tf_bot_reroute_run.cpp (no-progress avoid,
// report gate), CTfBot gains a small per-link fail ring { from, to, at } (8 entries).
// server/tf_zombie_server.cpp: per zombie the take-off height and time (set when FL_ONGROUND goes off), the 4 Hz ledge probe, and in Shove the
// ShoveAllowedClimbing gate before tf_knockback::ZombieShove (no bot data: the same for bots and human zombie players).
```

## Files to create / change (fork `game/primext/`)

`game_shared/bot/tf_bot_climb.{h,cpp}`, `server/bot/tf_bot_climb_run.cpp`, `server/bot/tf_bot.cpp`, `server/bot/tf_bot_reroute_run.cpp`,
`server/bot/tf_bot.h`, `server/bot/tf_bot_zreach_test.cpp` (`holder=bot`, the counters, the summary), `game_shared/tf_knockback.{h,cpp}`,
`server/tf_zombie_server.{h,cpp}`, `server/tf_zombie_test.cpp` (a new `knock climb` scene). Tests: `client/tf_bot_selftest.cpp` and
`client/tf_zombie_selftest.cpp` (new functions only). `TACTICAL_FORCE.md` ("Zombies reach high ground (P15cj)" and the knockback paragraph).
hl: CLAUDE.md and the three agent wiring blocks (the clause above).

## Tests to define

- `tf_bot_selftest` `TestZombieLinkAvoid`: jump link, 1 fail -> 3 s; 5 / 6 fails -> 3 / 20 s; walk link -> today's value (30, 60, round);
  NaN today -> unchanged; `ZombieReportsLink` jump false / walk true; `TryCounts` 0.9 / 1.1 s, NaN.
- `tf_zombie_selftest` `TestShoveAllowedClimbing`: the four combinations; `InAirOnClimb` rise 15.9 / 16 u, 1.0 / 1.1 s, on the ground, NaN;
  `OnNarrowLedge` floor 15.9 / 16 u, drop 31.9 / 32 u, in the air, NaN.
- `tf_test_zombie knock climb` (server, test build, cs_italy_cz): a zombie placed on the facade moulding (node 483) and one in a crouch-jump
  from the barrel are hit by a 30-damage bullet: no shove, `shove-skip` logged, health lowered; the same zombie on the street is shoved.
- `tf_test_zreach run spots_italy.txt 60 4 0 holder=bot` (new argument; the old form keeps the frozen host): the `TFZREACH` lines with the new
  counters and `TFZREACH summary reached=<n> of=<m> median=<s>`.

**Existing tests that must change:** none (`tf_test_zreach` keeps its old arguments and meaning; `TestFollowerCrouchJumpLanding`, `TestClimbRule`
untouched).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`)

1. Step 1 table: cs_italy_cz spots 0-3 (deck) with `holder=bot`, 10 trials each, 4 zombie bots from street nodes 15-32 m away, 60 s: reached,
   median time, and the R3.x counters, **before** (tf-base-416), **after P15cp.2 / P15cp.4 only**, and **after this task**.
   Target: 9 of 10 or better per deck spot; median at most 60 % of the before.
2. Spots 4-13 (cs_italy_cz) and the 8 de_dust2_cz spots: no fewer reached, no slower (control).
3. A natural Zombie round on cs_italy_cz with the human bots on the balcony (P15ci.5d) and the host spectating: the time from the first zombie
   under the balcony to the first zombie on the deck, 5 rounds before / after; screenshots (right side of the facade) of zombies on the moulding
   and on the deck.
4. `TFNAV source=waypoints` on both maps (waypoints win; the mesh not read); self-tests 0 failed incl. `TestNavSourcePriority`.
5. Real-build smoke: `scripts\smoke-map.bat cs_italy_cz 40` and a 120 s Zombie match with 8 bots, quiet `engine.log` clean.

## Done when

The targets of evidence 1 met (or the shortfall shown with its counters and reported); controls not worse; self-tests and smoke
clean; TACTICAL_FORCE.md updated; fork PR merged and tagged; hl gitlink bumped.
