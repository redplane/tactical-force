# P15ci.5c: Human bots take high ground first, hunt only after a quiet time: implementation plan

No approval gate (the human wants the result, 2026-12-25; HG1 to HG8 answered "all recommended"). Fork branch `tf/zombie-human-bots-high-ground-first` from `tf-base-379`, hl branch `features/zombie-human-bots-high-ground-first`. Worktree `D:\big-projects\hl\.claude\worktrees\agent-a3b7e2b63342af693` with its own `dist` (engine and imported assets copied from `D:\big-projects\hl-botstuck\dist\x64`, read only) and its own submodules.

## Changes (fork `game/primext/`)

- `game_shared/bot/tf_bot_zombie.{h,cpp}`: add `OverlookDropU`, `HasRoom`, `WaysIn`, `HighGroundScore`, `AssignHighSpots`, `KeepWalkingToSpot`, `HuntQuietFor`, `HuntDue` (with the test-only quiet override argument, default 0), `HuntOver` and the constants; remove `HuntChance`, `RollRole`, `RerollAllowed` (D5, HG6).
- `server/bot/tf_bot_zombie_server.h`, `server/bot/tf_bot_zombie_run.cpp`: the high-ground list built once per map (`BuildHighSpots`: pre-filter, room, overlook drop, platform and ways in, best score first 3 m apart, log `TFBOT highground`), tier 0 in `Build` (the `Tier` lambda gets the high mode: the spots' own scores, the bots' budgets of countdown + 10 s, `AssignHighSpots`), the countdown's end time and the per-group quiet clock (`NoteZombieContact`, `GroupQuietS`, `CountdownEndedAt`, `HighSpots`, `HighInfo`, `OnInfected` reports), `ZombieHumanThink` (no roll: every bot is a holder at the countdown's end; the 15 s late walk then the stop `why=late`; the contact reports; the hunt start for an aggressive bot at its place after 45 s; the hunt end and the return to its slot of the group; no second roll), `ZombieContactAt` / `ZombieSeenAt` / `ZombieQuietS` on `CTfBot`.
- `server/bot/tf_bot.{h,cpp}`: the new members (`m_zRoleSerial`, `m_zLateOk`, `m_zHuntFought`, `m_zOwnContactAt`, `m_zHuntStartAt`, `m_zLastZombieSeenAt`; removed `m_zRerolled`, `m_zRolledSerial`), `ClimbCareful()` in the four `m_za.on` places of `StepWalk` (D9).
- `server/bot/tf_bot_manager.cpp`: test-build cvar `tf_dev_bot_zombie_quiet` (seconds of quiet, 0 = the real 45 s).
- `server/bot/tf_bot_zombie_test.cpp` (test build): stages `highground`, `onhigh`, `trait`, `quiet`, `hunter`; `roles` now checks "every living human bot is a holder, none a hunter" right after the countdown's end (HG8).
- `client/tf_bot_selftest.cpp`: new tests `TestZombieHuntQuiet` (replaces `TestZombieHuntRoll`), `TestHuntOver` (replaces `TestZombieReroll`), `TestOverlookAndRoom`, `TestHighGroundScore`, `TestHighSpotAssignment`, `TestLateWalk`.
- `TACTICAL_FORCE.md`: "Bots in a Zombie match (P15ci.5)": the high-ground tier, the quiet-time hunt, the careful climb.
- hl: this folder (plan, evidence), the `game/primext` gitlink. No FGD, weapon, loadout, ballistics, back or ground row; no waypoint change; no `CLAUDE.md` wiring change; no `tf_version.h` change; no database, no environment variable.

Branch / PR: fork PR `tf/zombie-human-bots-high-ground-first` into `master`, merge, tag `tf-base-380`; hl PR `features/zombie-human-bots-high-ground-first` into `main` bumping the gitlink.

## Test cases

Client `tf_bot_selftest` (pure, all in `client/tf_bot_selftest.cpp`):

- `TestOverlookAndRoom`: `OverlookDropU` (one open drop, all blocked 0, a NaN entry skipped, the largest of several, null / n 0 / negative n), `HasRoom` (2 of 8 no, 3 yes, 8, 4 of 4, negative, more than tested, 0 tested), `WaysIn` (2 walk + 1 jump = 2.5, 0, 0.5, negative -> -1).
- `TestHighGroundScore`: 95.9 u < 0, 96 u >= 0, 0 u; higher better up to 384 u and equal above; fewer ways better, equal from 8; the balcony (320, 0.5) beats a street over a market (160, 5) and equals 320/48 + 7.5; NaN drop, NaN ways, negative ways < 0.
- `TestHighSpotAssignment`: the best score first although a lower spot has more bots; maxPerSpot and cheapest first; a bot over its budget stays -1; a taken spot's neighbourhood skipped; the 6 m separation between the spots given; an earlier assignment kept; null / zero inputs; NaN and negative scores never used. `TestSpotAssignment` is untouched.
- `TestLateWalk`: 0 and 14.9 yes; 15, 60, -0.1, NaN no.
- `TestZombieHuntQuiet` (replaces `TestZombieHuntRoll`; keeps its trait-name and role-name checks): `HuntQuietFor`, `HuntDue` at 44.9 / 45 / 300, not settled, NaN / negative / 0, neutral and defensive never (0, 45, 1000, 1e9 s, with and without the override), the override.
- `TestHuntOver` (replaces `TestZombieReroll`): target dead; fought and 10 s / 9.9 s; not fought and 60 / 1000 s; NaN and negative.

Live (`tf_test_botzombie human ...`, test build; cs_italy_cz with its `.pwf`, then de_dust2_cz): `highground`, `onhigh`, `roles`, `trait`, `quiet`, `hunter`; plus the `TFBOTZ` lines (see Evidence).

## Existing tests touched (confirmed by the human, HG8)

`tf_bot_selftest` `TestZombieHuntRoll` and `TestZombieReroll` (replaced, their trait / role name checks kept), and the live stage `roles` of `tf_bot_zombie_test.cpp` ("every bot rolled" becomes "every bot is a holder"). Nothing else changes (`TestCampSpotScore`, `TestSpotAssignment`, `TestMeetingCentre`, `TestFollowerCrouchJumpLanding`, `TestClimbRule`, `TestNavSourcePriority` untouched).

## Database impact / environment variables

None. Test-build cvar `tf_dev_bot_zombie_quiet` only.

## Evidence (test build, own dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900)

As the architecture design: before (`tf-base-379`) and after on cs_italy_cz (9 bots, the real countdown, rounds), balcony screenshots and a climb clip, the real 45 s quiet scene with the reset control, the climb log (no stuck closure on the balcony route), de_dust2_cz control, self-tests, real-build smoke runs and a single-player smoke run. Results go in `evidence/` of this folder and are summarised at the end of this file.

## Changes made beyond the design (found while measuring; engineering refinements, all inside the approved behaviour)

- **A bot is not "at its place" on another level (`kHoldHeightU` 48 u).** The first after-runs showed bots "arriving" at the cs_italy_cz balcony spot while standing on the street 152 u below it (the plan-view distance was 0.8 m, and a walk that ended under the balcony counted as "the last metres are straight"). `ZombieHumanMove` and `ZombieHoldDistM` now count a bot more than 48 u above or below its place as not there.
- **"Few ways in": a high-ground spot has at most `kHighWaysMax` 4 ways in (`FewWaysIn`).** Without it a weak spot (cs_italy_cz node 280: drop 128 u, 6.5 ways in, score 4.2) took groups across the map and 19 of 72 bots stopped on the way ("stop ... why=late"); with it, 1 of 72. The balcony (0.5), the north upper area and de_dust2_cz node 56 stay.
- **Not on a ledge (`EdgeSafe`).** A spot and a member's place of a high group must have a wall or floor within 56 u in 8 directions (the lip node 490 outside the west railing is out: a bot that "arrived" there fell 300 u).
- **A member that stops 15 m or more from its place drops the spot for the map** (`kLateBadM`, the P15ci.5b rule for an unreachable spot, here also for the late stop).
- **A hunt that never fought ends after `kHuntGiveUpS` 90 s** (`HuntOver` 4th argument): from the balcony toward a zombie hidden 73 m away on a node the bot could not route to the hunter stood on the deck for 100 s; now it gives up (`TFBOTZ hunt-end ... why=gave-up`), goes back to its place and the group's clock restarts. Not demonstrated live (the evidence hunt ends are `lost`); pinned by `TestHuntOver`.
- **A hunter of a group of one (or whose mates live) walks back to its slot**; only the rest of a group of 2 or more being all gone holds where the hunt ended (the first version held in place for a group of one).
- Test-build only: cvars `tf_dev_bot_zombie_quiet` and `tf_dev_bot_climb_careful` (0 = the before of the climb evidence), stages `goto` and the others listed above.

## Results (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, own dist in this worktree, `tf_mode zombie`, 9 bots + the host, the real 20 s countdown)

Harnesses are the `evidence/run_*.sh` scripts (the driver `.tools/drv.sh` of the worktree); summaries `evidence/summary-*.txt`, filtered logs `evidence/raw/`. Before = the fork at `tf-base-379`, after = this branch, same harness and maps, 8 rounds each. Numbers count living human bots at the countdown's end (END) and 16 s later (LATE); infected bots are no longer counted.

| | before (`tf-base-379`) | after |
|---|---|---|
| cs_italy_cz: hunters at END / LATE | 24 of 47 (51 %) / 14 of 31 | **0 of 54 / 0 of 41** |
| cs_italy_cz: bots on the west balcony deck END / LATE | 2 of 47 / 1 of 31 | **7 of 54 / 9 of 41** |
| cs_italy_cz: `TFBOT highground` | (none) | 4 spots, best node 486: drop 320 u, ways in 0.5, score 14.2 (the balcony, 5 ms) |
| cs_italy_cz: members at their place at the countdown's end | 67 of 72 (93 %) | 57 of 72 (79 %), 1 late stop in 8 rounds |
| de_dust2_cz: hunters at END / LATE | 22 of 54 / 19 of 48 | **0 of 53 / 0 of 36** |
| de_dust2_cz: members at their place at the countdown's end | 60 of 65 (92 %) | 61 of 72 (85 %), 0 late stops (the high spots get 10 s more) |
| de_dust2_cz: `TFBOT highground` | (none) | 2 spots, best node 56: drop 218 u, ways in 2.0 |

The balcony holds 1 to 2 bots in a round, not two groups of four: the spawns are scattered over the whole map (P15ci.7) and only a bot within about 28 s of running of the facade can take it (a group's route to node 486 is 520 to 2900 u). Of the 11 bots a balcony spot was given to in the 8 rounds, 9 ended on the deck; the 2 others (round 8) missed the barrel hop, which the two failed climbs closed for the map load (see the climb).

**Self-tests** (`tf_bot_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest` with `TestNavSourcePriority`, `tf_nav_selftest` and every other suite, `evidence/selftests.txt`): 37 suites, 0 failed; `tf_bot_selftest` 1546 passed.

**Waypoints win:** `TFNAV source=waypoints map=cs_italy_cz pwf=valid` (the patched `.pwf`, sha256 `ebc5e945...`) in every cs_italy_cz run.

**The quiet-time hunt, the real 45 s** (`evidence/run_quiet.sh`, `raw/quiet-a.txt`, `raw/quiet-b.txt`; cs_italy_cz, bots 3 / 4 / 5 on the balcony as aggressive / neutral / defensive, the one zombie hidden and frozen):
- no hunt before the quiet time: `hunter 3 0` ok at 20.7 s and 42.7 s of quiet; `TFBOTZ hunt-start bot=3 trait=aggressive quiet=45.0` (45.1 in the second run), 3 s after the 42 s check;
- the neutral and the defensive bot are still holders at 68 s of quiet (`hunter 4 0`, `hunter 5 0` ok);
- control (`quiet-b`): a zombie shown to bot 3 at 30 s for 3 s: `TFBOTZ quiet-reset group=0 after=31s`, `hunter 3 0` ok at 47 s (quiet 14.1 s), the hunt starts at quiet 45.1 s, about 76 s after the countdown's end;
- the end of a hunt (`raw/hunt-dust2.txt`; de_dust2_cz, `tf_dev_bot_zombie_quiet 5` only to shorten the wait): the hunter walked 67 m to the hidden zombie and fought it, the zombie was hidden again, `TFBOTZ hunt-end bot=3 why=lost -> holder`, the clock restarted (`quiet-reset after=10s`) and the bot walked back to its place.
- Not demonstrated live: hunting from the balcony on cs_italy_cz. In `quiet-a` / `quiet-b` the zombie was hidden on a node the hunter could not route to from the deck: it never left the deck (the 90 s give-up above is the safety for that; `hunt1` / `hunt2` runs show the same from the street under the balcony).

**The climb (HG7)** (`evidence/run_climbtrials.sh`, `raw/trials-*.txt`; 6 independent map loads each, one human bot put at the foot of the barrel and sent to deck node 486, ok when on the deck 25 s later): with the careful climb 4 of 6 reach the deck and **no** `TFNAV stuck` closure of a balcony link (the 2 misses are an 8 s `TFNAV no-progress from=481 to=482`, the barrel hop); with `tf_dev_bot_climb_careful 0` (the behaviour before) 3 of 6, and `TFNAV stuck from=484 to=485` closed that link in 3 of the 6 loads. Four bots one after the other to nodes 486 to 489: 4 of 4 arrived (`climb2`, `climb-shots`). Four bots put at the barrel at the same moment fail more (`climb1`: 2 no-progress reports on 481 -> 482 closed the link): the barrel hop is the weak point of the route for a bot at 135 u/s, and a closed link stays closed for the map load.

**Screenshots** (`evidence/shots/`, judged by eye): `balcony-from-the-street.jpg` (four human bots at the railing seen from the canyon street), `balcony-on-the-deck.jpg` (on the deck, three of four bots), `balcony-side-view.jpg`. The climb clip (barrel, moulding, deck lip, railing; test build, so the debug path line and console text show) is `D:\big-projects\hl\.tools\p15ci5c-videos\p15ci5c-balcony-climb.mp4`, never committed (a copy stays in this worktree's `.tools`).

**Real build** (`scripts\build-game.bat x64`, kind `game`): a Zombie match with 8 bots for 150 s on cs_italy_cz, the quiet `engine.log` holds no `Host_Error` / `Sys_Error` / crash (`evidence/real-zombie-engine.log`); `scripts\smoke-map.bat cs_italy_cz 40` (single-player): `logcheck: engine log OK (0 warnings)` (`evidence/smoke-real-sp.txt`). Single-player code is untouched (every change sits behind `ZombieHuman()` / `MatchOn()`).
