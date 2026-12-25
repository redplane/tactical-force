# P15ci.5c: Human bots take high ground first, hunt only after a quiet time: architecture design

- **Task:** P15ci.5c (`plans/2026-12-21_2026-12-25/zombie-human-bots-high-ground-first/`), the human's report of 2026-12-25 on cs_italy_cz.
- **Depends on:** P15ci.5 (`tf-base-354`), P15ci.5b (`tf-base-357`), zombie-bot-group-4, italy-balcony-waypoints (`tf-base-368`, the patched `cs_italy_cz.pwf`, sha256 `ebc5e945...`).
- **Branches:** fork `tf/zombie-human-bots-high-ground-first` from the latest tag (`tf-base-379` today); hl `features/zombie-human-bots-high-ground-first`.
- **Status: CONFIRMED (2026-12-25): the human answered HG1 to HG8 with "all recommended" (every recommended answer below is the decision), including the replacement of the existing tests of HG8.**
- **Author:** architect agent, 2026-12-25. Code read at fork `0bec1c70` (`tf-base-379`), the patched `cs_italy_cz.pwf` (491 nodes) parsed read-only. No production code.
- **Single-player:** untouched (bots are multiplayer only; every change sits behind `ZombieHuman()` / `tf_zombie_server::MatchOn()`).

## Questions HG1 to HG8: RESOLVED 2026-12-25 (the human: "all recommended")

| # | Question | Decision (the recommended answer, confirmed) |
|---|---|---|
| HG1 | How long is "a long time with no zombie showing up" before an aggressive bot goes hunting? | **45 s** (`kHuntQuietS`). The countdown is 20 s and the default round 2:30, so about 130 s of live play: 45 s is a real wait, still leaves time for a hunt, and is longer than a zombie bot needs to cross cs_italy_cz (~4000 u at 250 u/s = 16 s). Alternatives: 30 s or 60 s. |
| HG2 | What do neutral and defensive bots do after the quiet time? | **They never hunt: they hold the high ground for the whole round.** The human named only the aggressive bot; the Human side wins on time-up (D1.9), so holding is the winning play. Alternative: a neutral bot hunts with 50 % after twice the quiet time, a defensive bot never. |
| HG3 | What does a hunter do when its hunt ends? | **It walks back to its group's place as a holder, and the group's quiet clock starts again** (a new hunt only after another 45 s of quiet). A hunt ends when the zombie it went for is dead, or when it has fought and then seen no zombie for 10 s (`kHuntOverLostS`). Alternative: a hunter hunts for the rest of the round. |
| HG4 | How far may a bot go for high ground, and how long may it keep walking after the countdown? | **A route it can run in the countdown plus 10 s (`kHighExtraS`; about 3200 u, 82 m, at 147.5 u/s x 0.8), and it keeps walking up to 15 s after the countdown ends (`kLateWalkS`)**, fighting on the way. Beyond that the bot takes today's nearer spot. Alternative: any distance (more bots on the balcony, more bots caught in the open by the first zombies). |
| HG5 | What counts as "a zombie showing up", and whose clock is it? | **Per group: any member saw a zombie, heard one, or was hit by one** (the bot's memory: `Seen`, `LastSeen`, `Heard`, `Hit`; the server's knowledge of every position, `KnowSource::Server`, does not count), and a member being infected. A bot with no group has its own clock. Alternative: each bot's own clock (an aggressive bot could then leave while its mates are fighting out of its view). |
| HG6 | A holder whose group is all gone (today: rolls once more, Z27). | **It keeps holding its place; no second roll.** An aggressive one still hunts after the quiet time. |
| HG7 | Human bots climbing the balcony route (crouch-jumps on the barrel, the moulding, the deck lip) | **They get the careful climb the zombie bots got in italy-balcony-waypoints** (land on the ledge before the next node, a slow 90 u/s approach in the last 120 u of a crouch-jump link, a 4 s stuck window on a jump link, no teammate strafe on a jump link), for a human bot of a Zombie match only. Without it a human bot's first missed crouch-jump reports the link stuck after 1 s and **closes the balcony route for the whole map**, zombies included. Alternative: every bot in every game play. |
| HG8 | Existing tests that must change (see "Existing tests that must change") | **Confirm**: `TestZombieHuntRoll` and `TestZombieReroll` are replaced by the quiet-time rule tests, and the server stage `tf_test_botzombie human roles` checks "every bot is a holder at the countdown's end" instead of "every bot rolled". |

## Root cause (why the bots did not take the balcony on cs_italy_cz)

Found from the code at `tf-base-379`, the patched `cs_italy_cz.pwf`, and the cs_italy_cz group logs of zombie-bot-group-4 (`plans/2026-12-21_2026-12-25/zombie-bot-group-4/evidence/raw/after2-italy.txt`, 8 rounds of 9 bots):

1. **The balcony is not a candidate spot.** `CampNodes` (`server/bot/tf_bot_zombie_run.cpp`) offers only waypoints with the zombie-camp flag `kNodeZmHmCamp` (none on cs_italy_cz), else the camp / sniper flags (44 nodes on cs_italy_cz, `source=waypoint-camp`). The balcony nodes 484 to 490 added by `scripts/assets/italycz_balcony.py` today and the old island node 401 all have **flags 0**. The balcony can only be picked by chance: as the best-scoring waypoint within 10 m of a meeting point (a group centre) or by tier 2 for a lone bot near it. In the 8 logged rounds only a bot that **spawned on it** got it (node 401, `path=113`, alone).
2. **Reachability decides first, height only breaks ties.** `AssignSpots` takes the spot the **most bots can reach in the countdown budget** first; the score (`CampSpotScore`) only breaks a tie. With the P15ci.7 random spawns over the whole map, the balcony is within the ~1900 u budget of few bots, so a street-level spot that 3 or 4 bots reach always wins. The logs: 36 groups in 8 rounds, the spot height relative to the group centre -117 to +124 u, most spots on the street or the lower market (z -152).
3. **The score barely rewards height and rewards the wrong "few ways in".** `CampSpotScore` gives 1 point per 48 u above the mean height of **all** bots (spread over z -250 to +160 on this map), and up to 8 points for a low `linkCount` of the single node. A dead-end street node with one link scores like a balcony: node 283 `(-486,182,8)`, 1 link, scored 11.4 and won; a link count is not the number of ways into a place.
4. **The countdown is a hard deadline.** At the countdown's end a holder that has not arrived "stops where it is" (`ZombieHumanThink`, `TFBOTZ stop`), so a farther high spot is never worth choosing.
5. **Half the bots leave at once to hunt.** At the countdown's end each bot rolls `RollRole`: aggressive 80 %, neutral 50 %, defensive 20 %; with the trait mix 60 / 20 / 20 (`tf_bot_profile.h`) that is **50 % of the bots hunting from the first second** (0.2 x 0.8 + 0.6 x 0.5 + 0.2 x 0.2), plus a second roll for a holder whose group is gone. A hunter seeks the nearest zombie by the server's knowledge (`KnowSource::Server`): this is the "they kept hunting zombie" the human saw.
6. **A human bot could not climb the route anyway.** The careful climb of italy-balcony-waypoints (`FollowParams::landJumps`, the 4 s stuck window on jump links, the 90 u/s ledge approach, no strafe on jump links) is gated on `m_za.on` (zombie bots only, `server/bot/tf_bot.cpp` `StepWalk`). A human bot that misses the 61 u crouch-jump onto the barrel reports the link stuck after 1 s, which closes the link **for the whole map**.

Not causes: the waypoint graph (the balcony is linked since `tf-base-368`, `TFNAV source=waypoints`), the arrival machinery of P15ci.5b (93 % of members at their place), the hold itself (a holder at its place stays: news hunts and the duel advance are already off for `ZombieHolder()`).

## Goal

A human bot of a Zombie match goes with its group to the best high ground it can reach (the cs_italy_cz west balcony first) and holds it; only an aggressive bot leaves to hunt, and only after its group has had no zombie contact for the quiet time.

## Decisions

| # | Decision |
|---|---|
| D1 | **High-ground spots (once per map, server).** On the first build of a map `tf_bot_zombie_server` lists the high-ground spots of the graph (waypoints or mesh, whichever `tf_nav_source::Choose` picked; nothing is added to the graph). A node is a candidate when (a) a cheap pre-filter holds: a graph node within `kReliefRadiusM` 6 m horizontally lies at least `kHighGroundMinU` 96 u lower; (b) **it overlooks a drop**: of 16 directions from the node's floor + 18 u, at least one is open for 1 m and a down trace 1, 2 or 3 m out (before any wall) finds floor at least 96 u below (or none within 1024 u); `OverlookDropU` = the largest such drop; (c) **room for a group**: at least `kRoomMinPoints` 3 of 8 points 48 u around the node have floor within 8 u of the node's floor and the standing hull fits (this rejects the 4 u moulding, the barrel top and the 4 u railing cap); (d) its strongly connected part is the main one (`tf_bot_nav::Component`). Its **ways in** (`WaysIn`): the links into its platform (the graph nodes within 6 m whose floor is within 48 u of its floor) from nodes outside the platform; a walk link counts 1, a jump or crouch-jump link `kJumpWayWeight` 0.5. On cs_italy_cz the deck nodes 484-490 and 401 form one platform whose only way in is the crouch-jump 483 -> 484 (0.5); the north upper area (nodes 101-111, 334-337, 352-355, 380, 381, 461, 473, 476, 478; floor 110 to 143) is the second high ground. Cost: about 130 pre-filtered nodes x 56 traces on cs_italy_cz, once per map (`TFBOTZ highground map=<m> candidates=<n> spots=<k> ms=<t>`). |
| D2 | **High-ground score (pure).** `HighGroundScore( overlookDropU, waysIn )` = min( drop, 384 ) / 48 + ( `kWaysCap` 8 - min( waysIn, 8 )); < 0 when the drop is below 96 u, ways in < 0 or NaN. The balcony: 6.7 + 7.5 = 14.2; a street over a lower market with 5 walk ways in: about 3.3 + 3 = 6.3. `CampSpotScore` stays for the fallback tiers. |
| D3 | **Tier 0: high ground first (assignment).** `Build` runs a new tier before today's tiers: the candidates are the high-ground spots; each bot's budget is `SpotBudgetU( speed, countdownLeft + kHighExtraS )` (HG4: 10 s); the cost is the bot's own route (the existing searches, `kMaxSearches` shared). The new pure `AssignHighSpots` takes **the best score first** (not the most bots): the best spot takes up to `kGroupMax` 4 bots that reach it, cheapest routes first, then the next best spot at least `kSpotSeparationM` 6 m from every spot given, and so on. A bot no high spot takes goes through today's tiers unchanged (camp waypoints and meeting points within the countdown budget, then tier 2). Log `TFBOTZ group ... source=high drop=<u> ways=<w>`. The balcony holds 2 groups (spots 486/487 and 489 are 11 m apart). |
| D4 | **The late walk.** At the countdown's end a holder that has not arrived keeps walking to its place for `kLateWalkS` 15 s (`KeepWalkingToSpot( sinceCountdownEndS )`); it fights a zombie it sees on the way (the brain's `FightEnemy` runs above `ZombieHumanMove`, as today) and backs away under the 8 m rule; at 15 s it stops where it is (`TFBOTZ stop ... why=late`). The arrival rules of P15ci.5b are unchanged. |
| D5 | **No roll at the countdown's end (replaces Z27).** Every human bot is a `Holder` from the countdown's end (`TFBOTZ role bot=<n> trait=<t> role=holder why=countdown-end`). `HuntChance`, `RollRole` and `RerollAllowed` are removed (HG6). |
| D6 | **The quiet clock (HG5).** Per group (a bot with no group: its own), `tf_bot_zombie_server` keeps `lastContactAt`, set to the countdown's end and moved forward by `NoteZombieContact( group, time )`. Each human bot, in `ZombieHumanThink` (10 Hz), reports the newest `Seen` / `LastSeen` / `Heard` / `Hit` entry of a living zombie in its memory (`CTfBot::ZombieContactAt`); `OnInfected` reports the victim's group. `GroupQuietS( group, now )` = now - lastContactAt. |
| D7 | **The hunt trigger (HG1, HG2).** Pure `HuntQuietFor( p )`: Rusher (aggressive) `kHuntQuietS` 45 s, Normal and Careful `kNeverHunt` (-1). `HuntDue( p, quietS, settled )`: true when the trait's quiet time is >= 0, quietS >= it, and the bot is settled (at its place, or its late walk ended); NaN false. When due, the bot becomes a `Hunter` (`TFBOTZ hunt-start bot=<n> trait=aggressive quiet=<s> group=<g>`) and the existing hunter code runs (the nearest living zombie by the server's knowledge, a `HuntEnemy` task every 0.5 s). |
| D8 | **The end of a hunt (HG3).** Pure `HuntOver( targetAlive, foughtSinceStart, sinceZombieSeenS )`: the target is dead, or the bot fought since the hunt started and has seen no zombie for `kHuntOverLostS` 10 s. Then the bot is a `Holder` again, its place is its slot of the group (`MemberPos`, `ZombieSetHold`), and the group's clock restarts (`NoteZombieContact( group, now )`). Log `TFBOTZ hunt-end bot=<n> why=<killed|lost> -> holder`. A hunter of a group that is all gone holds where its hunt ended. |
| D9 | **Careful climb for human bots (HG7).** In `CTfBot::StepWalk` the four `m_za.on` gates of italy-balcony-waypoints use `ClimbCareful()` = `m_za.on || ZombieHuman()`. Nothing else in the movement layer changes; other game plays are untouched. |
| D10 | **Unchanged:** the groups of at most 4, 6 m spot separation, the members' places, crouching, `IsGrouped`, `BackAway`, `ZombieModeWant`, grenades (P15ci.5b), the drift (Z28), the zombie bots, the waypoint files (no new flag: the high-ground test finds the balcony by itself), `tf_version.h`. |

## Database changes / API changes

None (no database, no network API). No new network message.

## Environment variables

None. Test-build cvar only (`#ifdef TF_DEV_TESTS`): `tf_dev_bot_zombie_quiet <s>` (0 = the real `kHuntQuietS`), for quick scenes; the evidence also shows the real 45 s.

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (pure, both DLLs): additions
namespace tf_bot
{
constexpr float kHighGroundMinU = 96.0f, kReliefRadiusM = 6.0f, kJumpWayWeight = 0.5f, kWaysCap = 8.0f;	// D1, D2
constexpr int kRoomMinPoints = 3;									// D1 (c): of 8 points 48 u around the spot
constexpr float kHighExtraS = 10.0f, kLateWalkS = 15.0f;						// D3, D4 (HG4)
constexpr float kHuntQuietS = 45.0f, kNeverHunt = -1.0f, kHuntOverLostS = 10.0f;			// D7, D8 (HG1, HG3)
// D1 (b): the largest drop of the open directions (drops[i] < 0: that direction is blocked or has no sample); NaN entries skipped; 0 when none
float OverlookDropU( const float *drops, int n );
bool HasRoom( int pointsWithFloor, int pointsTested );			// D1 (c): >= kRoomMinPoints of 8; false for bad counts
float WaysIn( int walkLinksIn, int jumpLinksIn );			// D1: walk + kJumpWayWeight x jump; negative counts -> -1
float HighGroundScore( float overlookDropU, float waysIn );		// D2: < 0 when not high ground or unusable
// D3: like AssignSpots, but the best score first (each spot takes up to maxPerSpot bots that reach it, cheapest first); same arrays and return
int AssignHighSpots( const float *costU, int nBots, int nCands, const GroupPos *cand, const float *score, const float *budgetU, int maxPerSpot, float separationU, const GroupPos *taken, int nTaken, int *spotOf );
bool KeepWalkingToSpot( float sinceCountdownEndS );			// D4: [0, kLateWalkS); NaN false
float HuntQuietFor( Personality p );					// D7: Rusher kHuntQuietS, else kNeverHunt (HG2)
bool HuntDue( Personality p, float quietS, bool settled );		// D7
bool HuntOver( bool targetAlive, bool foughtSinceStart, float sinceZombieSeenS );	// D8
// removed: HuntChance, RollRole, RerollAllowed (D5, HG6)
}

// server/bot/tf_bot_zombie_server.h: additions
namespace tf_bot_zombie_server
{
struct HighSpot { int node; float dropU, waysIn, score; };
int HighSpots( const HighSpot *&out );		// D1: the map's list (built on the first Build of a map, cleared by LevelStart)
void NoteZombieContact( int group, float time );	// D6 (group -1: ignored; the bot keeps its own clock)
float GroupQuietS( int group, float now );	// D6: now - lastContactAt; the countdown's end is the first contact
float CountdownEndedAt( void );		// D4: the time the countdown of this round ended (-1 during it)
}

// server/bot/tf_bot.h (CTfBot): additions
float ZombieContactAt( void ) const;		// D6: newest Seen / LastSeen / Heard / Hit entry of a living zombie in m_mem (-1 none)
bool ClimbCareful( void ) const;		// D9: m_za.on || ZombieHuman()
float m_zOwnContactAt;  float m_zHuntStartAt;  bool m_zHuntFought;  float m_zLastZombieSeenAt;	// D6 - D8
// removed members: m_zRerolled, m_zRolledSerial (no roll)
```

## Files to create / change (fork `game/primext/`)

- `game_shared/bot/tf_bot_zombie.{h,cpp}`: the pure rules above; remove `HuntChance`, `RollRole`, `RerollAllowed`.
- `server/bot/tf_bot_zombie_server.h`, `server/bot/tf_bot_zombie_run.cpp`: the high-ground list (D1), tier 0 in `Build` (D3), the group clocks (D6), `ZombieHumanThink` (D4, D5, D7, D8), `ZombieHumanMove` (the late walk).
- `server/bot/tf_bot.{h,cpp}`: the members, `ClimbCareful()` in `StepWalk` (D9).
- `server/bot/tf_bot_zombie_test.cpp`: the stages below (test build only); `server/bot/tf_bot_manager.cpp` registers `tf_dev_bot_zombie_quiet` (test build).
- `client/tf_bot_selftest.cpp`: the new tests and the two replaced ones (HG8).
- `TACTICAL_FORCE.md`: "Bots in a Zombie match (P15ci.5)": the high-ground tier, the quiet-time hunt, the careful climb.
- hl: this folder (plan, evidence), the `game/primext` gitlink. No FGD, weapon, loadout, ballistics, back or ground row; no waypoint file change; no `CLAUDE.md` wiring change.

## Tests to define

Client `tf_bot_selftest` (pure):

- `TestOverlookAndRoom`: `OverlookDropU` (one open drop 160, all blocked -> 0, a NaN entry skipped, the largest of several, n 0 / null); `HasRoom` (2 of 8 no, 3 of 8 yes, 8 of 8, negative or more than tested -> false); `WaysIn` (2 walk + 1 jump = 2.5, 0 / 0 = 0, negative -> -1).
- `TestHighGroundScore`: 95.9 u -> < 0, 96 u -> >= 0; higher better up to 384 u, equal above; fewer ways better; the balcony (320, 0.5) beats a street over a market (160, 5); NaN and negative ways < 0.
- `TestHighSpotAssignment`: `AssignHighSpots` puts the best-score spot first even when a lower spot is reachable by more bots (the case that failed on cs_italy_cz); at most 4 per spot, cheapest first; the 6 m separation; a bot over its budget is left for the next tier (`spotOf` -1); a taken spot's neighbourhood skipped; null / zero inputs return 0. `AssignSpots` is unchanged (its test stays as it is).
- `TestLateWalk`: `KeepWalkingToSpot` 0, 14.9 yes; 15, -0.1, NaN no.
- `TestZombieHuntQuiet` (replaces `TestZombieHuntRoll`, keeps its trait-name and role-name checks): `HuntQuietFor` aggressive 45, neutral and defensive -1; `HuntDue` aggressive at 44.9 no, 45 yes, not settled no, NaN no; neutral and defensive never (at 0, 45, 1000 s).
- `TestHuntOver` (replaces `TestZombieReroll`): target dead -> over; fought and 10 s unseen -> over, 9.9 s not; not fought and 60 s unseen -> not over (still walking to it); NaN not over.

Server `tf_test_botzombie human` (test build, cs_italy_cz with its `.pwf`, then de_dust2_cz):

- `highground`: the map's high spots are listed; on cs_italy_cz a spot on the balcony platform (box x -1130..-600, y 600..850, floor 160) has the best score and its ways in are 0.5; the moulding (483), barrel (482) and railing positions are not spots.
- `onhigh <seconds>`: after the countdown + seconds, ok when every bot that tier 0 gave a high spot is within 2.5 m of its place (or its plan failed and it fell back, logged).
- `trait <bot> <aggressive|neutral|defensive>`: sets the bot's trait for the scene (drift base too).
- `quiet <group>`: prints the group's quiet seconds; `hunter <bot> <0|1>`: ok when the bot's role is (not) hunter.
- `roles` (changed, HG8): ok when every living human bot is a holder right after the countdown's end.

`TestNavSourcePriority` (`tf_navmesh_selftest`) passes unchanged; every other suite 0 failed.

## Existing tests that must change

**CONFIRMED by the human 2026-12-25 (HG8).**

- `client/tf_bot_selftest.cpp` `TestZombieHuntRoll`: pins `HuntChance` 0.8 / 0.5 / 0.2 and `RollRole`; the roll is removed by the human's new rule. Its trait-name and role-name checks move to `TestZombieHuntQuiet`.
- `client/tf_bot_selftest.cpp` `TestZombieReroll`: pins the second roll of a lone holder (Z27), removed by HG6.
- `server/bot/tf_bot_zombie_test.cpp` stage `roles`: checks "every bot rolled"; becomes "every bot is a holder at the countdown's end".

No other existing test changes (`TestCampSpotScore`, `TestSpotAssignment`, `TestMeetingCentre`, `TestFollowerCrouchJumpLanding`, `TestClimbRule` stay as they are).

## Evidence plan (test build, `TF_EXPECT_KIND=test`, own dist in the worktree, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900, `+tf_mode zombie`)

1. **Waypoints win:** `TFNAV source=waypoints` on cs_italy_cz (the patched `.pwf` installed in the worktree's own dist).
2. **Before / after on cs_italy_cz, 9 bots, the real 20 s countdown, 8 rounds each** (the zombie-bot-group-4 harness `run_arrive.sh` with the map parameter): per round the `TFBOTZ group` lines (`source=high` and the spot), the count of bots on the balcony box and on any high spot at the countdown's end and 15 s later, and the `TFBOTZ role` lines. Before (`tf-base-379`): the balcony only for a bot spawned on it, about half the bots hunting at 0. After: the balcony holds its 2 groups in every round where at least one bot can reach it in the countdown + 10 s, every bot is a holder at 0, high spots first.
3. **Screenshots** (judged by eye, as the human asks for visual work): from the street below the balcony and on the deck, bots standing and crouching at the railing during the countdown and after it; one shot of a bot taking the barrel / moulding crouch-jumps. A short clip by `scripts\record-clip.ps1` (or `scripts\make-clip.py`) of a group climbing and holding the balcony.
4. **The quiet-time hunt (the real 45 s):** one group on the balcony with one bot set aggressive and the others neutral and defensive (`trait`), every zombie hidden and frozen (`tf_test_botzombie zombie hide <z>`, `freeze <z>`): `TFBOTZ hunt-start` for the aggressive bot at quiet 45 s (not before: `hunter <bot> 0` at 40 s), the neutral and defensive bots still at their places at 90 s. Control: a zombie unfrozen and shown to the group at 30 s resets the clock: no hunt at 45 s, the hunt at about 75 s. Then the hunter's return (`TFBOTZ hunt-end ... -> holder`, back on the balcony).
5. **The climb:** `TFBOTZ arrive` for human bots on nodes 484 to 490, and no `stuck` closure of links 481 -> 482, 482 -> 483, 483 -> 484 in the logs (before: human bots sent there with the 1 s window, after: the careful climb).
6. **de_dust2_cz control:** 8 rounds; high spots where the map has them, arrival at the place at the countdown's end (P15ci.5b metric) not below the 92 % of zombie-bot-group-4 for the bots with a fallback spot; no `Host_Error`.
7. **Self-tests:** `tf_bot_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest` (`TestNavSourcePriority`), `tf_nav_selftest`, 0 failed.
8. **Real build:** `scripts\build-game.bat x64`, a Zombie match with 8 bots for 150 s on cs_italy_cz (quiet `engine.log`: no `Host_Error` / `Sys_Error` / crash), `scripts\smoke-map.bat cs_italy_cz 40` (`logcheck` OK), and a single-player smoke run (unchanged).

## Done when

The human has answered HG1 to HG8; the self-tests and the `tf_test_botzombie human` stages pass; the evidence shows the balcony held on cs_italy_cz and the aggressive bot leaving only after the quiet time; both builds and the smoke runs are clean; `TACTICAL_FORCE.md` is updated; conventions met (SP untouched, waypoints win, no engine edit).
