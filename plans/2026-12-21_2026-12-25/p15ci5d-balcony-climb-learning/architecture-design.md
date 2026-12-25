# P15ci.5d: A reliable balcony climb, nearest high ground first, and learned trips: architecture design

- **Task:** P15ci.5d (`plans/2026-12-21_2026-12-25/p15ci5d-balcony-climb-learning/`), the human's request of 2026-12-25 after P15ci.5c.
- **Depends on:** P15ci.5c (`tf-base-380`: tier 0 high ground, the late walk, the careful climb HG7), italy-balcony-waypoints (`tf-base-368`, the patched `cs_italy_cz.pwf`, sha256 `ebc5e945...`), P15cb.5 (the per-map learning file `maps/<map>.tfdanger`: its key, codec and decay are the pattern here), P15cg.1 (the no-progress rule and the two-reporter link closure).
- **Branches:** fork `tf/balcony-climb-learning` from the latest tag (`tf-base-383` today); hl `features/p15ci5d-balcony-climb-learning` (this design is committed there).
- **Status: BC1 to BC9 RESOLVED by the human on 2026-12-25 with "all recommended"** (every row of the table below is the answer as written in its "Recommended answer" column: BC1 per-map store `maps/<map>.tfclimb`, survives restarts, never committed; BC2 straight to the balcony when it fits, else the nearest high ground with the balcony as a later upgrade; BC3 one shared store, times per unit of run speed, half-life 1 h of play, weight cap 20, discarded on a climb-code version change; BC4 move up after the countdown only after 15 s without zombie contact, trip <= 20 s, chance >= 60 %; BC5 go at >= 60 % with the 80 % time fitting, give up at that time + 5 s or 3 failed tries, prior 2 s and 75 % per climb link; BC6 learned closure (< 15 % after >= 6 attempts by >= 2 bots, reopen after 3 min), a failed climb no longer drops the spot, the rest keeps P15cg.1 / P15ci.5b; BC7 both sides of a Zombie match, tight links only; BC8 the whole group moves up; BC9 24 rounds in 3 runs of 8 + 8 rounds of de_dust2_cz). No existing test has to change (see "Existing tests that must change"). The developer started on the same day; see `implementation-plan.md`.
- **Author:** architect agent, 2026-12-25. Code read at fork `1d4eb6f` (`tf-base-383`); the climb measured live with a test build of `tf-base-383` in the agent's own dist (no code change, only the existing `tf_test_botzombie human goto/status` and `tf_bot_debug 1`) and offline against the BSP clip hulls. No production code.
- **Single-player:** untouched. Every change sits behind `ClimbCareful()` (a bot of a Zombie match) or `ZombieHuman()` / `tf_zombie_server::MatchOn()`; the learning file is read and written only by a multiplayer server that runs a Zombie match.

## Open questions BC1 to BC9 (each with the recommended answer; the human decides)

| # | Question | Recommended answer (alternatives) |
|---|---|---|
| BC1 | **Where does the learning live?** | **Persisted per map: `maps/<map>.tfclimb` in the writable game folder, beside `<map>.tfnav` and `<map>.tfdanger`** (P15cb.5 pattern: BSP name / size / FNV-1a 64 hash in the header, a learning-model version, a checksum; a foreign, damaged, truncated or older-model file is discarded, never trusted; saved every 60 s of play with news and at map end). It is runtime data the game writes, never committed (`.tools`-like: the dist is git-ignored; the human's game creates its own on its first Zombie match). Alternatives: per map load (forgotten at every map change: the bots relearn the barrel every time, 3 to 5 rounds); per match (the same, lost on a server restart). |
| BC2 | **What does "nearest high ground first, but try to reach the highest" mean at the countdown's start?** | **Straight to the best high ground when it fits; otherwise the nearest one, with the best as its upgrade.** A bot whose learned trip to the best spot (the balcony) has a chance of at least 60 % and fits the countdown + the 15 s late walk goes straight there (no detour); every other bot's group takes the **nearest** high ground (the shortest learned trip, not the best score) and moves up later when the learning says it can (BC4). Alternative: every group always secures the nearest first and then moves up (slower to the balcony; a group near the balcony would stop on a lower spot on its way). |
| BC3 | **Is the learning shared, and how does it fade?** | **One store per map shared by every bot** (human and zombie bots record climbs; human bots record trips); times kept per unit of run speed (a slow bot with a heavy weapon expects a longer trip); **old records fade with a half-life of 1 h of play** (the same clock and rule as the danger store), **a record's weight is capped at 20** (new evidence always moves it), and a change of the climb code bumps the model version (the old file is discarded). Alternatives: per bot (a new bot knows nothing); no fade (a past bad patch dominates for ever); a half-life in rounds (10 rounds). |
| BC4 | **May a group move up after the countdown (during the live round)?** | **Yes, carefully:** only when the group has had no zombie contact for 15 s (`kUpgradeQuietS`), the learned live-phase trip takes at most 20 s (`kLiveTripMaxS`, its 80 % time) and its learned chance (arrived, not infected or killed on the way) is at least 60 %. Live-phase trips are learned apart from countdown trips (the risk differs). Alternative: move up only during the countdown and the late walk (simpler; the balcony keeps 1 to 2 bots per round, the limit the human wants lifted). |
| BC5 | **The thresholds: when to go, when to give up?** | **Go** when the learned chance is at least 60 % (`kGoMinP`) and the learned 80 % trip time fits the time available. **Give up** when the trip has taken longer than its learned 80 % time + 5 s (`kGiveUpSlackS`), or one climb link failed 3 times on this trip (`kClimbTries`); then the nearest other high ground that still fits, else the group's previous high ground, else hold where it is. With no record the route model decides: the route at 80 % of the bot's run speed, 2 s and a 75 % chance per climb link (`kClimbPriorS`, prior Beta(3, 1)). |
| BC6 | **A failed climb and the map-wide closure (P15cg.1, P15ci.5b).** | **For careful climbers (both sides of a Zombie match) on a jump or crouch-jump link that has a climb plan (D-A1), a failure is recorded in the learning, not in the two-reporter ledger**: such a link is closed only when its learned success stays below 15 % after at least 6 attempts by at least 2 bots, and it is offered again after 3 min of play (one bot tries it). A failed climb no longer drops a high spot for the map (P15ci.5b `unreachable`, `kLateBadM`): a high spot is dropped only when the graph has no route to it at all. Every other link and every other bot keeps P15cg.1 and P15ci.5b exactly. Alternative: keep the closure and clear it at every round start. |
| BC7 | **Who gets the new take-off (run-up line, window, back-off) and the queue?** | **The careful climbers of a Zombie match (human and zombie bots, `ClimbCareful()`), on tight jump links only** (a crouch-jump link, or a jump link rising more than 30 u). The zombie bots use the same route and gain the same fix (the human's "zombie bots unchanged unless the climb fix is shared": it is shared). Bots of the other game plays are unchanged. Alternative: every bot in every game play (de_dust2_cz has 8 tight links; it would need its own evidence in every game play). |
| BC8 | **Does the group move up together?** | **Yes: the whole group** (P15ci.5 keeps the members together): the slowest living member's estimate decides, every member goes, a member that gives up on the way goes to the nearest other high ground (D-C3). Alternative: per bot (a group splits on every upgrade). |
| BC9 | **Evidence length.** | **At least 24 rounds on cs_italy_cz from an empty store (3 runs of 8 rounds, the file kept between the runs: a server restart in the middle), 8 rounds of de_dust2_cz as the control**, 9 bots, the real 20 s countdown. Alternative: 40 rounds (a clearer trend, about 2 h of game time). |

## Root cause of the barrel-hop failures (measured)

### How it was measured

- **Live**, test build of `tf-base-383` (the P15ci.5c code; built from a clone of the fork in `.tools`, no source change) in this worktree's own dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, a 600 s countdown (no zombie), `tf_bot_debug 1`: per trial a fresh map load, one human bot put at the foot of the balcony (`tf_dev_bot_place 2 -846 880 44 270`, the P15ci.5c trial position) and sent to deck node 486 (`tf_test_botzombie human goto 2 486`); its position and duck state sampled **every frame** (60 Hz) for 12 s with `tf_test_botzombie human status`. Harnesses `evidence/run_barrel.sh` (bots put at a start point) and `evidence/run_approach.sh` (bots start on the north street and walk in by themselves), readers `evidence/summary.py` (a first automatic pass), `evidence/trace.py` (the per-frame trace the tables below were read from) and `evidence/dump_evidence.py`; the agent's driver `.tools/drv.sh` is the P15ci.5c one with this worktree's root.
- **Offline**, against the BSP clip hulls of `cs_italy_cz.bsp` (`.tools/geo/barrel.py`, `barrel_sim.py`, from the italy-balcony-waypoints `bsp.py`): the standing-hull floor around the barrel, and a pmove-like integration of the crouch-jump (60 Hz, gravity 800, jump 268.3 u/s, the duck in the air lifts the feet 18 u: hull 3 with the same origin; a face stops the horizontal speed, a down move into solid is a landing) for take-off points and speeds.

### What the numbers say

**Live, one bot, 10 fresh map loads** (`evidence/raw/single-trials.txt`; the per-frame traces by `evidence/trace.py`). The bot walks south from `(-846,880)` into node 481:

| What happened | Trials |
|---|---|
| link 481 -> 482 became current while the bot was still 12 to 24 u north of 481 (the 24 u reach), already within 40 u of 482: **crouch-jump on the very first frame** | 10 of 10 |
| the first jump's direction: **straight south into the facade** (x unchanged over the first 10 frames in the air, y -12 to -21 u), west toward the barrel only once | 9 of 10 south |
| the first jump peaked with the feet at the barrel's height (origin 89 ducked, feet 71) at x -849 to -852, still 12 to 15 u east of the first place the hull can stand on the barrel top (hull centre x -864, `evidence/barrel.py`): **landed on the barrel top on the first jump** | **0 of 10** |
| it came down at `(-857, 850)`, **in the corner of the barrel's bevel and the facade** (origin z 57 to 74 ducked: feet 39 to 56) | 10 of 10 |
| out of the wedge by an immediate second crouch-jump (it came to rest on the 40 u stub, feet 39 to 44, on the ground) | 4 of 10 (deck at 2.1 to 2.4 s) |
| out of the wedge by the 4 s stuck nudge ("jump and strafe") | 4 of 10 (deck at 5.9 to 6.4 s) |
| hanging on the bevel (feet 51 to 56: a steep face, not ground, so no jump is possible) until the 8 s no-progress reported the link and the bot gave up 486 | **2 of 10** (once even after the nudge) |
| **on the deck within 12 s** | 8 of 10 |

**Live, four bots at once, 6 fresh map loads** (`evidence/raw/four-bot-summary.txt`, `four-bot-trials.txt`; `run_approach.sh`: the bots start on the north street and walk the waypoint path into 481 by themselves, all sent to deck nodes at the same moment):

| What happened | Count |
|---|---|
| bots that reached the deck (`TFBOTZ arrive` on 486 to 489) | **9 of 24** |
| trials where all four reached the deck | **1 of 6** |
| trials where link 481 -> 482 was **closed for the map** (two different bots' no-progress reports) | **5 of 6**, 8 to 13 s after the start |
| trials where the street link 261 -> 481 was closed too (stuck reports in the jam on the kerb) | 1 of 6 (reported in 3) |
| stuck and no-progress lines | 94 |

The per-frame traces show why: every bot on the kerb within 24 u of 481 is "on the link" and jumps at once from where it stands. One jumped from 21 u east of 481 straight south over the facade's corner into the side alley (ended at `(-832, 818)`, off the route), one hung on the facade at `(-826, 850)`, one hung in the barrel corner at `(-858, 850)`, and the fourth crept crouched behind them (the corner was taken); none of them waited for the others.

**Offline, the crouch-jump onto the barrel against the clip hulls** (`evidence/barrel_sim.py`): the take-off points along a line toward node 482 from which the hull lands on the barrel top (feet x on the kerb, floor 8):

| line (y) | 90 u/s | 135 u/s |
|---|---|---|
| 850 (the link's own line, along the facade) | none | none |
| 852 | 1 u (x -833) | none |
| 856 to 876 (8 to 26 u off the facade) | 13 to 16 u (x about -821 to -834) | 20 to 21 u (x about -803 to -822) |

So the barrel is a fair crouch-jump from a run-up line a hand's width off the facade (the window is 8 to 9 frames at 60 Hz), and no jump at all along the waypoint line itself.

### The causes, in order

1. **The link starts already inside the take-off radius, so the bot jumps at once, in the wrong direction.** Node 481 is 38 u from node 482 (`(-846,850)` to `(-884,848)`). The follower counts 481 reached within 24 u (`FollowParams::minReach`), so the link 481 -> 482 starts while the bot still walks along its previous link (from the north street: heading south, into the facade). Its first frame on the link is within `tf_nav::kTakeoffNear` 40 u of 482, and `TakeoffNow` jumps "whatever the probes say": the ledge-aware take-off of P15cb.6 / P15cg.1 (`TakeoffReady` with the face trace and `TakeoffAtLedge`) never runs on this link. The bot leaves the ground with its speed pointing at the facade, not at the barrel; in the air it can steer only about 30 u/s (air acceleration), not enough to reach the barrel top.
2. **The waypoint line hugs the facade, where no crouch-jump lands.** The rise is 61 u for a reach of 63 u (45 u apex + the 18 u duck lift): the feet are above the barrel top only between 0.27 s and 0.40 s after take-off. Along the link's own line (y 848 to 852, the facade and the 4 u moulding beside the hull) the simulated landing window is **none at any speed from 105 u/s, 1 u at 90 u/s** (a corner of the barrel's bevel and the 40 u wall stub at the facade catch the hull first). **8 u or more away from the facade (y 856 to 876) the window is 13 to 16 u wide at 90 u/s and 20 to 21 u at 135 u/s** (feet x -821..-834 at 90 u/s; -803..-822 at 135 u/s): a take-off 25 to 40 u before the barrel's hull edge, on a line parallel to the link but off the wall.
3. **The missed first jump ends in the corner of the barrel's bevel and the facade, and the rest is luck.** Every first jump came down at `(-857, 850)`. When the hull came to rest on the 40 u stub at the facade (feet 39 to 44, on the ground), the bot crouch-jumped again at once and that second jump, from 31 u higher, cleared the barrel (4 of 10, deck in about 2.2 s). When it stopped higher, hanging on the bevel (feet 51 to 56: a steep face, so pmove does not count it on the ground and no jump is possible), it waited for the careful climb's 4 s stuck window; the nudge ("jump and strafe") then freed it in 4 of 10 and not in 2 of 10, which ran into the 8 s no-progress report. The climb that works today is an accident of the geometry, not the planned crouch-jump.
4. **Two failures and the route is gone, for the bot and for the map.** After 8 s of no progress the P15cg.1 rule reports the link (`TFNAV no-progress from=481 to=482`), the bot avoids it for the round (`kRoundAvoid`), finds no path to 486 (`result=NoPath`) and after 20 failed plans P15ci.5b drops node 486 for the map (`TFBOTZ unreachable ... node=486`); a second bot's report closes the link for every bot (`kBlockReporters` 2). With several bots at once there is no queue at all: each bot within 24 u of 481 jumps from where it stands (into the facade, into the side alley, into the occupied corner), a bot that cannot get past the hanging one counts no progress too (only the teammate-spacing wait is excused), and two reports close the barrel for the whole map load within 8 to 13 s (5 of 6 four-bot trials).
5. **The speed model is inconsistent.** Within 120 u of a crouch-jump target the careful climb slows the bot to 90 u/s (`kLedgeApproachSpeed`), but the take-off distance of the probe rule is computed for `tf_speed::kBaseMaxSpeed` 147.5 u/s; at 90 u/s a jump from the computed 55 u falls short. (Moot today on 481 -> 482 because of cause 1, but it would bite the moment cause 1 is fixed alone.)

Not causes: the waypoint graph (the links are right; nothing is added at run time, P15cb), the crouch itself (the duck comes on the first frame in the air, `ButtonsFor` style 7), the moulding and the deck-lip links (P15ci.5c: 4 of 4 bots arrived one after the other once on the barrel; here every single bot that got onto the barrel reached the deck about 1 s later), the bot's weapon speed as such.

## Goal

Human bots of a Zombie match get up the cs_italy_cz balcony reliably, one at a time when several arrive; each group secures the nearest high ground it can reach in time and moves up to the best high ground when its learned trip time and success say it can; the bots learn per map, across rounds and server restarts, how long each trip and climb really takes and how often it fails, and use it to decide when to go and when to give up.

## Decisions

### Part A: the climb (careful climbers, tight links; BC6, BC7)

| # | Decision |
|---|---|
| A1 | **A climb plan per tight link, from a simulation of the jump against the world.** A tight link is a jump or crouch-jump link (`kLinkJump`, crouch by `LinkNeedsCrouchJump`) whose rise is more than `kTightRiseU` 30 u. The first time a careful climber needs it on a map load, the server computes its plan (`tf_nav_climb::Plan`, cached per map load, at most one plan per server frame): for lateral offsets of the take-off line from the link line (-24 to +24 u in 4 u steps), approach speeds (`kPlanSpeeds` 60, 90, 135 u/s, capped at the bot's run speed) and take-off points along the line (every 2 u, 0 to 96 u before the far node), the pure integrator `SimulateJump` (60 Hz, gravity, 268.3 u/s, air duck lift 18 u for a crouch-jump, a face stops the horizontal speed, a landing ends it) flies the hull through a `IJumpWorld` probe (the server's: `UTIL_TraceHull` with the standing and duck hulls); a take-off succeeds when it lands with the feet within 8 u of the far node's floor and within 48 u of it across. The plan is the (offset, speed) with the **widest** contiguous window of successful take-off points (ties: the smaller offset, then the lower speed): `ClimbPlan { valid, lineFrom, dir, offsetU, speedU, nearU, farU }` (the window's two ends along the line, in units from the far node). A link with no window at all keeps today's careful climb (logged `TFCLIMB plan ... valid=0`). Cost: about 13 x 3 x 48 flights of at most 40 frames, 2 hull traces a frame, about 75 k traces; the budget is 25 ms per plan (the developer measures it, `ms=` in the log; over budget the plan is spread over frames, one lateral offset per frame). Log `TFCLIMB plan from=<n> to=<n> offset=<u> speed=<u/s> window=<near>..<far> width=<u> ms=<t>`. On cs_italy_cz 481 -> 482 the simulation above gives a line 8 to 24 u off the facade and a 13 to 21 u window. |
| A2 | **The take-off executor (`CTfBot::ClimbStep`, careful climbers on a link with a valid plan).** Run-up point R = the window's far end + `kRunUpU` 40 u back along the plan line. The executor takes over as soon as the follower's next link is a planned tight link and the bot is within `kClimbEngageU` 160 u of R (so the bot walks to R, not into the start node's 24 u reach, and never takes off just because the link became current). States: **Approach** (walk to R; the follower's target is overridden), **Align** (turn to the line, yaw within 10 degrees), **Run** (walk along the line at the plan speed, the lateral error steered out), **Takeoff** (jump when the feet are inside [near, far] along the line, the lateral error is at most 4 u and the speed is within 15 % of the plan speed; duck from the first frame in the air for a crouch-jump), **Air** (until on the ground). Landed on the far node's floor (feet within 8 u of it, within 48 u across): success, the follower advances. Landed lower, or overran the window without the conditions: a **try** is spent and the bot walks back to R (never a hop in place under the ledge). `kClimbTries` 3 tries per link per trip; then the link is avoided by this bot for 60 s and the trip may give up (C3). While the executor runs, the follower's stuck window and the P15cg.1 no-progress watch do not count (the executor has its own limit: 12 s per link per trip, `kClimbLinkMaxS`). A wedge (feet between the near floor + 18 u and the far floor - 8 u for 0.25 s, on the ground or hanging on a steep face) presses back along the line (air control frees the hull from the bevel) and walks back to R too; it never waits for a stuck window there. Rejected cheaper fix: only dropping `kTakeoffNear` for careful climbers would let the ledge probes run, but along the link's own line (y 850) the simulation finds no landing window at all: the line must move off the facade, which is what the plan gives. Log `TFCLIMB try bot=<n> from= to= try=<k> result=landed|short|wedge|overrun s=<t> takeoff=<along>,<lateral> speed=<u/s>`. |
| A3 | **One climber at a time (the queue).** `tf_nav_climb::Claim( link, ent, now )`: a tight link is held by one bot from Align to its landing (or its try failing), renewed every frame, expiring after 1.5 s without renewal or when the holder dies or leaves the link; then the next bot in arrival order takes it after a 0.5 s gap (the climber clears the barrel top). A careful climber whose next link is held stops at the first point of its path at least `kQueueBackU` 72 u from R (or where it stands if it is nearer), faces the link, and counts neither stuck nor no-progress while it waits (like the P15bb.5 spacing wait). The teammate strafe (`Avoid`) stays off on tight links (italy-balcony-waypoints). Log `TFCLIMB queue bot=<n> link=<from>-><to> behind=<ent> waited=<s>`. |
| A4 | **Failures are learned, not ledgered (BC6).** A careful climber never files `ReportStuck` / `ReportNoProgress` for a tight link with a plan; each try is a link record in the learning store (D-B1). The link is closed for careful climbers when its learned success is below `kCloseP` 15 % with a weight of at least 6 from at least 2 bots (the store keeps the last 4 reporters per link), and reopened after `kReopenS` 180 s of play; its path cost for careful climbers grows with its expected retries (D-B3). P15cg.1 is unchanged for every other link and bot (the ledger, `tf_test_botreroute ledger`, `kBlockReporters`). |
| A5 | **A high spot is dropped only when no route exists.** In `ZombieHumanMove` the P15ci.5b `unreachable` drop (`NoteBadSpot` after `kPlanTries` failed plans) and the P15ci.5c late stop drop (`kLateBadM`) apply to a high spot only when `tf_nav_world::FindPath` finds no route even past the bot's own avoids and the learned closures (`ignoreLearned`, an empty own blacklist); otherwise the failed trip is a learned record and the spot stays. Camp waypoints and meeting points keep P15ci.5b as it is. |
| A6 | **The probe speed matches the approach speed.** `TakeoffReady`'s fallback probe distance uses the bot's actual horizontal speed (as the ledge-top branch already does), not `kBaseMaxSpeed`, for careful climbers. Links without a plan only. |

### Part B: the learning store (BC1, BC3)

| # | Decision |
|---|---|
| B1 | **Records** (`tf_bot_learn::Store`, pure, both DLLs; world-keyed, so a graph change needs no reset): **LinkRec** per tight link (key: both nodes' floors rounded to 1 u, int16 x 3 each): `w` (tries, decayed), `wOk`, `meanTryS` (seconds from Takeoff to landing or failure), `meanLinkS` (seconds from reaching R the first time to the successful landing, retries and queue included), the last 4 reporter slots. **TripRec** per (origin key, destination spot key, phase): origin = a high spot's floor for an upgrade, or the 512 u cell of the bot's feet at the countdown start for a direct trip; phase = countdown (the trip started before the countdown's end) or live; `w`, `wOk` (arrived), `wInfected` (infected or killed on the way), `meanRunU` and `m2RunU` (Welford, of the arrival time x the bot's run speed: "seconds at 1 u/s"). **MapRec**: `walkFactor` (observed walking time / planned route time, weighted, prior 1.0). Caps: 1024 link records, 4096 trip records (the lightest go first). |
| B2 | **Decay and cap (BC3).** Every record's weights halve every `kLearnHalfLifeS` 3600 s of play (`gpGlobals->time` summed per frame, as P15cb.5; brought to now when read, no sweep); a weight above `kWeightCap` 20 after an add scales every channel of that record down to 20; below 0.05 a record is forgotten. Stored as decayed at the moment of saving. |
| B3 | **Estimates (pure).** Link: chance per try `p = ( wOk + 3 ) / ( w + 4 )` (prior 0.75); chance within the tries `pk = 1 - ( 1 - p )^kClimbTries`; time `tLink = ( meanLinkS x wOk + kClimbPriorS x 1 ) / ( wOk + 1 )`. Route model of a trip: `T_model = routeCostU / ( speed x kSpotTravelShare x walkFactor ) + sum( tLink )`, `P_model = product( pk )` (x `kLivePriorP` 0.8 in the live phase: the zombies). Trip: with a record, `T = ( w x meanRunU / speed + 2 x T_model ) / ( w + 2 )`, `P = ( wOk + 2 x P_model ) / ( w + 2 )`, `sd` = the record's (blended with 0.2 x T_model), `T80 = T + 0.84 x sd`; without one, `T80 = 1.2 x T_model`, `P = P_model`. Path cost of a tight link for careful climbers: `+ ( tLink x ( 1 / pk ) - kClimbPriorS ) x speed`, never negative, and `kClosedCostU` (no route) when closed (A4). |
| B4 | **The file (BC1).** `maps/<map>.tfclimb` through `fs::File` in the writable game folder, little-endian: magic `TFCLIMB\0`, file version 1, learning-model version `kClimbModel` 1, map name (32), BSP size, BSP hash (FNV-1a 64, the P15cb.5 key), play clock, the three record counts, the records, FNV-1a 64 checksum last. `Store::Parse` is defensive like `tf_nav_danger::Store::Parse`: a size cap (1 MiB), the exact size for the counts (counts over the caps refused before any allocation), the checksum, finite non-negative weights and times (clamped), map name / BSP size / hash / file and model version compared; anything unexpected -> discarded (`TFCLIMB discard map= why=`), the store starts empty and the next save replaces the file; a parse swaps in only a complete result. Saved every 60 s of play when something was recorded, and at level shutdown (`tf_nav_world::LevelShutdown`, beside `tf_nav_learn`). Loaded in `tf_nav_world` level init only when `gpGlobals->maxClients > 1` (never in single-player). Log `TFCLIMB load map=<m> result=valid|none|discarded links=<n> trips=<n> walk=<f>`. |
| B5 | **Hooks.** The executor (A2) adds a link record per try and per link; `ZombieHumanThink` starts a trip when a bot gets a high spot (D-C1, C2, C3) and ends it: `arrived` (at its place, its time), `gaveup` (C3), `infected` (`OnInfected`) or `killed`, `roundend` (dropped: not a failure). Log `TFCLIMB trip bot=<n> from=<key> to=<node> phase=<countdown|live> result=<r> s=<t> expected=<T80> p=<P>` (both builds: the evidence counts them). |

### Part C: where to go, when to move up, when to give up (BC2, BC4, BC5, BC8)

| # | Decision |
|---|---|
| C1 | **At the countdown's start (`Build`, tier 0 replaced).** For each bot and each high spot (the P15ci.5c list, best score first) within the searches budget: its route (the careful link cost of B3), `T80` and `P` (B3), the time available `avail = countdownLeft + kLateWalkS`. **Pass A, the best first:** `AssignHighSpots` (unchanged) over the pairs that pass `GoNow( P, T80, avail )`; **pass B, the nearest first:** the new pure `AssignNearestHighSpots` over the remaining bots' passing pairs: the cheapest `T80` pairs first, at most `kGroupMax` per spot, `kSpotSeparationM` apart, the spot's score only breaks ties. A group placed by pass B records its spot's score; its upgrade is decided live (C2). The bots no pass took go through today's tiers unchanged. Log `TFBOTZ plan group=<g> spot=<node> pass=best|nearest T80=<s> p=<P> avail=<s>`. |
| C2 | **Moving up (BC4, BC8).** Twice a second, per group holding a high spot that is not the best free one: when every living member is at its place, the server estimates the trip from each member's place to the best **free** high spot of a higher score (free = no group holds it or is heading for it; the balcony holds 2 groups) with one path search per group per 2 s; the slowest member's `T80` and the lowest `P` decide. During the countdown and the late walk: `GoNow( P, T80, countdownLeft + kLateWalkS )`. After it: `UpgradeLive( P, T80, quietS )` = quiet >= `kUpgradeQuietS` 15 s, `T80 <= kLiveTripMaxS` 20 s, `P >= kGoMinP`. On go: the group's spot becomes the better one (members' places recomputed, `MemberPos`), the old spot is kept as the group's `fallbackNode`, every member starts a trip. Log `TFBOTZ upgrade group=<g> from=<node> to=<node> T80=<s> p=<P> phase=<countdown|live> quiet=<s>`. |
| C3 | **Giving up (BC5).** Per bot with an active trip, in `ZombieHumanThink` (10 Hz): `GiveUp( elapsedS, T80, climbTriesSpent )` = elapsed > T80 + `kGiveUpSlackS` 5 s, or a link of the trip spent `kClimbTries`. Then the trip is recorded `gaveup`, and the bot's new place is: the nearest other high spot that passes `GoNow` with the time left (countdown and late walk, or `kLiveTripMaxS` live), else its group's `fallbackNode` if it has a route, else where it stands (the late stop of P15ci.5c). The P15ci.5c late stop (`KeepWalkingToSpot`, 15 s after the countdown) still ends a countdown trip. Log `TFBOTZ giveup bot=<n> to=<node> why=time|tries elapsed=<s> T80=<s> -> <node|fallback|hold>`. |
| C4 | **Unchanged:** the groups of at most 4, 6 m spot separation, the high-ground list and its score (P15ci.5c D1, D2), the quiet clock and the hunt (D6 to D8), the late walk (D4), crouching, `BackAway`, grenades, the drift, the zombie bots' brain (they only gain the climb of part A), the waypoint files, `tf_version.h`. |

## Database changes / API changes

None (no database, no network API, no new network message). The learning file is a game data file in the writable game folder (B4), not a database.

## Environment variables

None. Test-build cvars and commands only (`#ifdef TF_DEV_TESTS`): `tf_dev_climblearn 0|1|2` (0 = the store is neither read nor written and the route model decides; 1 = on, the real game's behaviour; 2 = record only, decisions from the model), `tf_dev_climblearn_halflife <s>`, `tf_dev_climblearn_info` (the records of the map), `_reset`, `_save`, `_reload`, `tf_dev_bot_climb_plan 0|1` (0 = the P15ci.5c careful climb, for the before / after), `tf_test_climb plan <from> <to>` / `queue` / `store` (below).

## Contract

```cpp
// game_shared/nav/tf_nav_climb.h (pure, both DLLs): the jump simulation and the climb plan (A1)
namespace tf_nav
{
constexpr float kPlanSpeeds[3] = { 60.0f, 90.0f, 135.0f };
constexpr float kTightRiseU = 30.0f, kRunUpU = 40.0f, kClimbEngageU = 160.0f, kQueueBackU = 72.0f, kPlanLateralMaxU = 24.0f, kPlanLateralStepU = 4.0f, kPlanAlongStepU = 2.0f, kPlanAlongMaxU = 96.0f;
constexpr float kLandTolZ = 8.0f, kLandTolXY = 48.0f, kTakeoffLateralTolU = 4.0f, kTakeoffSpeedTol = 0.15f;
class IJumpWorld { public: virtual ~IJumpWorld() {} virtual bool Solid( bool duckHull, const Vec3 &origin ) const = 0; };
struct JumpResult { bool landed; Vec3 landFeet; int frames; };
// one flight: feet on the start floor, horizontal speed along dir; crouch = the duck from the first frame in the air (feet +18 u)
JumpResult SimulateJump( const IJumpWorld &w, const Vec3 &takeoffFeet, const Vec3 &dir, float speedU, bool crouch, float gravity, int maxFrames );
bool TightLink( float riseU, bool jumpLink );
struct ClimbPlan { bool valid; Vec3 lineFrom, dir; float offsetU, speedU, nearU, farU; };	// nearU < farU: the window, units before the far node along the line
// the widest window over the offsets x speeds x take-off points (ties: smaller |offset|, then lower speed); maxSpeed caps the speeds
ClimbPlan PlanClimb( const IJumpWorld &w, const Vec3 &fromFloor, const Vec3 &toFloor, bool crouch, float gravity, float maxSpeed );
// A2: the take-off test of a running climber (along = units before the far node along the line; lateral = off the line; speed along the line)
bool TakeoffInWindow( const ClimbPlan &p, float alongU, float lateralU, float speedU );
enum class TryResult : unsigned char { Landed = 0, Short, Wedge, Overrun };
TryResult ClassifyTry( float feetZ, float nearFloorZ, float farFloorZ, float acrossToFarU, bool onGround, bool passedWindow );
}

// game_shared/bot/tf_bot_learn.h (pure, both DLLs): the learning store and the decisions (B1 - B4, C1 - C3)
namespace tf_bot_learn
{
constexpr int kClimbModel = 1, kClimbTries = 3, kMaxLinkRecs = 1024, kMaxTripRecs = 4096;
constexpr float kLearnHalfLifeS = 3600.0f, kWeightCap = 20.0f, kForgetW = 0.05f, kClimbPriorS = 2.0f, kGoMinP = 0.6f, kGiveUpSlackS = 5.0f;
constexpr float kUpgradeQuietS = 15.0f, kLiveTripMaxS = 20.0f, kLivePriorP = 0.8f, kCloseP = 0.15f, kCloseMinW = 6.0f, kReopenS = 180.0f, kClimbLinkMaxS = 12.0f;
enum class Phase : unsigned char { Countdown = 0, Live };
enum class TripResult : unsigned char { Arrived = 0, GaveUp, Infected, Killed, RoundEnd };
struct Key3 { int16_t x, y, z; };
struct LinkKey { Key3 from, to; };
struct TripKey { Key3 origin; Key3 dest; Phase phase; unsigned char originKind; };	// originKind 0 = a 512 u start cell, 1 = a high spot
struct LinkEstimate { float pTry, pWithinTries, timeS; bool closed; };
struct TripEstimate { float T, T80, P; bool fromRecord; };
class Store
{
public:
	void AddTry( const LinkKey &k, bool ok, float tryS, int reporter, float now );
	void AddLink( const LinkKey &k, float linkS, float now );		// a link climbed (retries and queue included)
	void AddTrip( const TripKey &k, TripResult r, float runU, float now );	// runU = seconds x run speed (arrivals only)
	void AddWalk( float observedS, float plannedS, float now );
	LinkEstimate Link( const LinkKey &k, float now ) const;
	float WalkFactor( float now ) const;
	bool Trip( const TripKey &k, float now, float &w, float &wOk, float &meanRunU, float &sdRunU ) const;
	void Advance( float playS );		// the play clock (tests)
	// the file (B4): Serialize / Parse with the BSP key; Parse returns false and leaves the store untouched for anything unexpected (why set)
	std::vector<uint8_t> Serialize( const char *map, uint32_t bspSize, uint64_t bspHash ) const;
	bool Parse( const uint8_t *data, size_t size, const char *map, uint32_t bspSize, uint64_t bspHash, const char *&why );
	int LinkCount( void ) const; int TripCount( void ) const;
};
TripEstimate EstimateTrip( float routeCostU, float runSpeed, float walkFactor, const LinkEstimate *links, int nLinks, Phase ph, const float *recW, const float *recWOk, const float *recMeanRunU, const float *recSdRunU );	// rec* null = no record
float LinkExtraCostU( const LinkEstimate &e, float runSpeed );		// B3: never negative; kClosedCostU when closed
bool GoNow( float P, float T80, float availS );				// C1, C2: P >= kGoMinP and T80 <= availS; NaN false
bool UpgradeLive( float P, float T80, float quietS );		// C2 (BC4)
bool GiveUp( float elapsedS, float T80, int triesSpentOnALink );	// C3 (BC5)
Key3 StartCell( float x, float y, float z );			// the 512 u cell (B1)
}

// game_shared/bot/tf_bot_zombie.h: addition (C1, pass B)
namespace tf_bot
{
// like AssignHighSpots, but the cheapest cost (seconds, T80) first; score breaks ties; same arrays and return
int AssignNearestHighSpots( const float *costS, int nBots, int nCands, const GroupPos *cand, const float *score, const float *availS, int maxPerSpot, float separationU, const GroupPos *taken, int nTaken, int *spotOf );
}

// server/nav/tf_nav_climb_server.h (server): plans, the queue, the learning store of the map
namespace tf_nav_climb
{
const tf_nav::ClimbPlan *Plan( int from, int to );		// A1: computed on first use (one per frame), cached per map load; null while pending
bool Claim( int from, int to, int ent, float now );		// A3: true when this ent holds the link now
void Release( int from, int to, int ent );
int Holder( int from, int to );
void LevelInit( const char *map );		// B4: load (multiplayer only), clear the plans and claims
void LevelShutdown( void );			// B4: save
void StartFrame( void );			// the play clock, autosave
tf_bot_learn::Store &Learn( void );
tf_bot_learn::LinkKey KeyOf( int from, int to );
float LinkCost( int from, int slot, float runSpeed );	// B3, for the careful climbers' search (an ILinkCost)
}

// server/bot/tf_bot_zombie_server.h: additions (C1 - C3)
namespace tf_bot_zombie_server
{
int GroupFallback( int group );			// C2: the group's previous high spot (-1 none)
bool SpotFree( int node, int exceptGroup );	// C2: no group holds or heads for it
void NoteTripEnd( int entIndex, tf_bot_learn::TripResult r );	// B5 (OnInfected, killed, round end)
}

// server/bot/tf_bot.h (CTfBot): additions
struct ClimbRun { int from = -1, to = -1, state = 0, tries = 0; float startedAt = -1.0f, stateAt = -1.0f, takeoffAt = -1.0f; bool queued = false; };
ClimbRun m_climb;						// A2, A3
bool ClimbStep( CBasePlayer *pl, const tf_nav::Steer &s, float dt );		// A2: true when the executor drove this frame
struct HighTrip { bool active = false; int dest = -1; tf_bot_learn::TripKey key; float startedAt = 0.0f, T80 = 0.0f, P = 0.0f, routeU = 0.0f, climbS = 0.0f; int triesMax = 0; };
HighTrip m_zTrip;						// B5, C3
```

## Files to create / change (fork `game/primext/`)

- New `game_shared/nav/tf_nav_climb.{h,cpp}`: `SimulateJump`, `PlanClimb`, `TakeoffInWindow`, `ClassifyTry`, `TightLink` (A1, A2).
- New `game_shared/bot/tf_bot_learn.{h,cpp}`: the store, its codec, decay, estimates and the decision rules (B1 - B4, C1 - C3).
- New `server/nav/tf_nav_climb_server.{h,cpp}`: the plans (a `UTIL_TraceHull` `IJumpWorld`), the claims, the map's store (load, save, autosave, the `TFCLIMB` lines), the careful link cost; hooked from `server/nav/tf_nav_world.cpp` (level init, shutdown, `StartFrame`, beside `tf_nav_learn`).
- `game_shared/bot/tf_bot_zombie.{h,cpp}`: `AssignNearestHighSpots`.
- `server/bot/tf_bot.{h,cpp}`: `m_climb`, `ClimbStep` in `StepWalk` before the follower's steer is used (careful climbers, tight link with a valid plan); the stuck window and `NoteWalkProgress` excused while the executor or the queue runs; `HandleStuck` files no ledger report for a planned tight link (A4); the probe speed (A6).
- `server/nav/tf_nav_world.cpp`: `TakeoffReady` gets the actual speed for the fallback probe of careful climbers (A6). No change to `ReportStuck` / `ReportNoProgress` / the ledger.
- `server/bot/tf_bot_zombie_run.cpp`, `tf_bot_zombie_server.h`: tier 0 as passes A and B (C1), the upgrade (C2), the trips and give-up (B5, C3), the spot-drop rule (A5), `TFBOTZ plan / upgrade / giveup` lines.
- `server/bot/tf_bot_manager.cpp`: the test-build cvars and commands.
- New `server/bot/tf_bot_climb_test.cpp` (test build): `tf_test_climb plan <from> <to>` (prints the plan; ok when valid with a window of at least 8 u), `queue` (two bots to one tight link: ok when they never are both past R at once), `store` (a live file round trip on the current map: write, reload, compare, a flipped byte discarded), and the stages added to `tf_test_botzombie human`: `trip <bot>` (the bot's active trip), `upgrade <group>` (forces the upgrade check), `learn` (prints the map's link and trip records).
- `client/tf_nav_selftest.cpp` / `client/tf_bot_selftest.cpp`: the new tests below.
- `TACTICAL_FORCE.md`: "Bots in a Zombie match: the human side (P15ci.5)" and "Zombie bots (P15ci.6)": the climb plan and queue, the learned trips, nearest first and the upgrade, the `.tfclimb` file.
- hl: this folder (plan, evidence), the `game/primext` gitlink; `.gitignore` already ignores `dist/` (the `.tfclimb` file lives in the dist's `maps/`). No FGD, weapon, loadout, ballistics, back or ground row; no waypoint change; no `CLAUDE.md` wiring change unless the human wants the `.tfclimb` rule there; no `tf_version.h` change.

## Tests to define

Client, pure (`client/tf_nav_selftest.cpp`, new functions, a synthetic `IJumpWorld` of boxes):

- `TestSimulateJump`: a 61 u box ledge 40 u ahead: a crouch-jump at 90 u/s from 30 u lands on top, from 10 u hits the face and falls back, from 70 u falls short; a standing jump onto 41 u lands, onto 46 u never; zero speed lands on the start floor; NaN / zero dir -> not landed; maxFrames 0.
- `TestPlanClimb`: a ledge with a wall along one side of the link line (the facade case): the plan's offset is away from the wall and its window at least 8 u; an open ledge: offset 0; a ledge out of reach (70 u): invalid; the speed cap respected; ties by smaller offset; `TakeoffInWindow` (inside, at both ends, 4.1 u lateral no, speed 16 % off no, NaN no); `ClassifyTry` (landed, short, wedge on the bevel, overrun); `TightLink` (30 / 30.1 u, a walk link).

Client, pure (`client/tf_bot_selftest.cpp`, new functions):

- `TestLearnLinkEstimate`: no record 0.75 / 1 - 0.25^3 / 2 s; 10 tries 9 ok -> about 0.86; the cap (100 adds keep w 20, the mean moves); the closure (below 15 % with 6 of weight from 2 reporters closed, from 1 reporter not, reopened after 180 s of play); `LinkExtraCostU` never negative, grows as p falls, the closed cost.
- `TestLearnDecay`: half the weight after 3600 s of play, forgotten below 0.05, a negative or NaN time step ignored, the decayed weight saved.
- `TestLearnFile`: round trip (the same bytes twice), a foreign map / BSP size / BSP hash / file version / model version discarded, bad magic, the count over the caps refused before allocation, NaN / negative / huge values, every truncation and every single-bit flip refused, an empty store.
- `TestEstimateTrip`: the model (route at 80 % speed x walk factor + links), the live prior 0.8, a record blended by weight (w 0 = the model, w 20 mostly the record), T80 > T, a slower bot expects a longer trip (run units), NaN inputs.
- `TestGoUpgradeGiveUp`: `GoNow` at P 0.59 / 0.6 and T80 at avail and above; `UpgradeLive` at quiet 14.9 / 15, T80 20 / 20.1, P 0.6; `GiveUp` at T80 + 5 / + 5.1, tries 2 / 3; NaN false.
- `TestNearestHighAssignment`: the nearest spot first even when a better one is reachable (pass B), at most 4 per spot, 6 m apart, a taken spot kept, over-the-avail pairs left -1, ties by score, null / zero inputs. `TestHighSpotAssignment` (pass A) is unchanged.

Server, test build (live):

- `tf_test_climb plan 481 482` on cs_italy_cz: valid, offset away from the facade (y of the line > 854), window >= 8 u; `plan 482 483`, `plan 483 484` printed; de_dust2_cz: every tight link planned, the time per plan logged (< 25 ms).
- `tf_test_climb queue` on cs_italy_cz: 4 bots sent to the barrel at once: at most one holder at any time, all four on the deck within 40 s.
- `tf_test_climb store`: the live round trip and the discard of a damaged file.
- `tf_test_botzombie human trip|upgrade|learn` used by the evidence.
- `TestNavSourcePriority` (`tf_navmesh_selftest`), `tf_test_botreroute ledger` (P15cg.1) and every other suite: 0 failed.

## Existing tests that must change

**None.** `TestHighSpotAssignment`, `TestLateWalk`, `TestZombieHuntQuiet`, `TestHuntOver`, `TestClimbRule`, `TestFollowerCrouchJumpLanding`, the `TakeoffNow` / `TakeoffAtLedge` / `TakeoffProbeDistance` checks (`tf_bot_selftest` 3446-3457, `tf_nav_selftest` 992-995), the ledger stage of `tf_test_botreroute` and the `tf_test_botzombie human` stages of P15ci.5c stay as they are: every rule they pin keeps its behaviour for the bots and links they cover (the new behaviour is new functions on new paths: careful climbers on planned tight links, high-spot trips). If the human answers BC6 or BC7 with the alternative (every bot), `TestTakeoffNow` 3448 ("within 40 u -> jump whatever the probes say") and the ledger stage would change, and this design would be **BLOCKED** on that confirmation.

## Evidence plan (test build, `TF_EXPECT_KIND=test`, own dist in the worktree, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900, `+tf_mode zombie`)

1. **Waypoints win:** `TFNAV source=waypoints map=cs_italy_cz pwf=valid` (the patched `.pwf`) in every cs_italy_cz run; `TestNavSourcePriority` passes.
2. **The barrel, before / after** (`run_barrel.sh`, `run_approach.sh`, the per-frame sampler): (a) 20 single-bot trials from the P15ci.5c position and 20 from the north street (the natural approach); (b) 10 trials of 4 bots sent at once. Before = `tf_dev_bot_climb_plan 0` (the P15ci.5c code), after = on. Metrics: take-offs, landings on the barrel, wedges, deck arrivals, seconds from the kerb to the deck, `TFNAV no-progress` / `stuck` reports on 481 -> 482 -> 483 -> 484, `TFCLIMB queue` waits. Pass: >= 9 of 10 single-bot deck arrivals, >= 9 of 10 four-bot trials all on the deck, no link closed.
3. **Learning over rounds (BC9):** cs_italy_cz, 9 bots, the real 20 s countdown, the store reset once (`tf_dev_climblearn_reset`), 3 runs of 8 rounds with the file kept (the second and third start with `TFCLIMB load ... result=valid`); per round from the logs: human bots on the balcony deck (box x -1130..-600, y 600..850, feet >= 150) at the countdown's end, +15 s and +45 s; `TFBOTZ plan` (pass best / nearest), `TFBOTZ upgrade` (countdown / live), `TFBOTZ giveup` (why), `TFCLIMB trip` results and the expected vs real times. Shown as a per-round table and the trend by blocks of 4 rounds. Control on the same harness: `tf_dev_climblearn 0` (the model only) for 8 rounds. Expected shape (a risk to state honestly in the results): once part A makes the climb reliable, the route model's prior is already close for the countdown trips, so the learning shows mostly as the expected-vs-real time error shrinking, fewer give-ups and late stops, and live-phase upgrades that are taken when they succeed and refused where bots were caught before; the occupancy rise comes from part A plus the upgrades. A run where the learning changes nothing measurable is reported as such, not tuned until it does.
4. **de_dust2_cz control:** 8 rounds: no `Host_Error`, arrival at the place at the countdown's end not below P15ci.5c's 85 %, the tight links planned, no dust2 link closed that P15ci.5c did not close.
5. **Screenshots and a clip** (judged by eye): a bot on the plan line and in the air over the barrel; four bots queueing at the kerb; the balcony with two groups. A clip by `scripts\record-clip.ps1` (or `scripts\make-clip.py`), kept in `.tools`, never committed.
6. **Self-tests:** `tf_bot_selftest`, `tf_nav_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest`, every suite 0 failed.
7. **Real build:** `scripts\build-game.bat x64`, a Zombie match with 8 bots for 150 s on cs_italy_cz (quiet `engine.log`: no `Host_Error` / `Sys_Error` / crash; the `.tfclimb` file written), `scripts\smoke-map.bat cs_italy_cz 40` (`logcheck` OK), and a single-player smoke run (no `.tfclimb` read or written).

## Done when

The human has answered BC1 to BC9; the self-tests and the live stages pass; the evidence shows the barrel climbed in >= 9 of 10 trials (single and four at once), the balcony occupancy rising over the rounds as the store fills, and the de_dust2_cz control clean; both builds and the smoke runs are clean; `TACTICAL_FORCE.md` is updated; conventions met (SP untouched, waypoints win, no engine edit, no game content committed).
