# P15cu.6b Ghost bots hunt led hostages and strike from behind more - evidence

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder in the worktree's `.tools`, `run.bat` windows of 640x360 (bot rounds, CPU) and 800x450 (stages), no mouse capture. Method of task 53: Ghost match (`+tf_mode ghost`), bots only (the host sits dead in the Special Force team), 5 Rebel (ghost) bots against 5 Special Force bots of every difficulty, `mp_roundtime 1.5`, `+tf_rounds_target 13`, `de_dust2` (`.pwf`), `cs_italy` (hostages, `.pwf`), `as_oilrig` (VIP, `.pwf`), `de_inferno` with `tf_dev_ghost_nomission 1` (no mission). The same build runs both columns: **before** = `tf_dev_ghost_b 0` (the code of tf-base-460 for everything this task changes), **after** = `tf_dev_ghost_b 1`. Logs, the cfgs and the extract scripts (`an6b.py`, `agg6b.py`, `why_first.py`) are in the worktree's git-ignored `.tools`. A match ends when one side has won 7 of 13 rounds, so a run is 6-13 rounds; several runs per map add up (parallel instances, the bots' random mix is different in each run, so the numbers are noisy: read them as a direction, not a precise rate).

## 1. Analysis of the task 53 logs: where the knife hits from the front come from

First knife hit of an engagement, by the reason the attack started (`TFBOT ghost-attack why=`), tf_dev_ghost_sneak 1 of task 53 (4 maps, 214 engagements):

| why | first hits | from behind |
|---|---|---|
| group-flash (charge at the players a mate's flashbang blinded) | 54 | 12 (22 %) |
| low-health-push (P15cl.6, a wounded ghost with mates pushes) | 46 | 5 (11 %) |
| fight-back (the ghost was hit first, within 10 m) | 37 | 0 |
| side | 27 | 6 (22 %) |
| busy (target reloading, planting, defusing) | 19 | 0 |
| flash-guess (own flashbang) | 17 | 7 (41 %) |
| behind | 10 | 5 (50 %) |
| vip | 3 | 0 |

A third of the first hits were charges at blinded players and a fifth at busy ones: straight runs that swung from wherever the bot arrived. Of 24 stealth swings (`behind`) 7 hit 45-60 degrees off the target's rear: they started at the edge of the 45 degree rear arc. 43 % of the first hits (low-health push, fight-back) are fights the design keeps (P15cl.6, P15cf.10): the ghost is hit first, or a wounded ghost with mates pushes at an aware player.

## 2. Bot rounds, before -> after (final code of the levers: s5; before: s1 + s2)

| map | rounds (before / after) | first knife hit of an engagement from behind | all knife hits from behind | stealth-started first hits from behind (behind, side, vip, flash-guess, group-flash) | flashbangs per round | ghost deaths per round | Rebel round wins |
|---|---|---|---|---|---|---|---|
| de_dust2 | 21 / 21 | 23 % (7 of 30) -> 22 % (13 of 58) | 15 % (8 of 52) -> **16 %** (18 of 113) | 26 % -> **39 %** (11 of 28) | 1.05 -> 1.48 | 2.52 -> 2.62 | 57 % -> 62 % |
| cs_italy | 13 / 16 | 29 % (7 of 24) -> 14 % (5 of 35) | 18 % (8 of 44) -> 10 % (6 of 63) | 40 % -> 33 % (4 of 12) | 1.23 -> 1.19 | 1.69 -> 2.50 | 92 % -> 88 % |
| as_oilrig | 14 / 8 | 20 % (1 of 5) -> 25 % (1 of 4) | 7 % (1 of 15) -> 22 % (2 of 9) | 20 % -> 25 % | 0.86 -> 0.50 | 0.79 -> 1.00 | 86 % -> 88 % |
| de_inferno (no mission) | 19 / 32 | 0 % (0 of 17) -> **28 %** (11 of 39) | 0 % (0 of 38) -> **24 %** (18 of 76) | 0 % -> **38 %** (10 of 26) | 0.95 -> 1.53 | 1.05 -> 1.12 | 63 % -> 66 % |
| **all** | 67 / 77 | 20 % (15 of 76) -> **22 %** (30 of 136) | 11 % (17 of 149) -> **17 %** (44 of 261) | 27 % (13 of 49) -> **37 %** (26 of 70) | 1.01 -> 1.34 | 1.58 -> 1.81 | 72 % -> 71 % |

- **AC1 / AC3 (from behind):** the 60 % of task 53 is **not reached** in natural bot rounds and this task does not claim it. What moved: all ghost knife hits from behind 11 % -> 17 % (the circle in the fight, D7.8, was the lever: the same code without it, run s3 + s4, gave 9 %), the stealth-started first hits 27 % -> 37 % (by class after: `behind` 9 of 14, `flash-guess` 9 of 17, `group-flash` 8 of 24, against 2 of 6, 2 of 9, 6 of 20 before), first hits 20 % -> 22 %. The remaining share is not stealth: of 136 first hits after, 24 are low-health pushes (2 from behind), 25 fight-backs (1) and 17 busy targets (1): fights the ghost is pulled into (it is hit first, or a wounded ghost pushes an aware player with mates). Raising them further needs a decision on the P15cl.6 push and the P15cf.10 fight-back (they are kept, as the description says), not another approach tweak.
- Ghosts are not passive: Rebel round wins 72 % -> 71 %, flashbangs per round 1.01 -> 1.34, ghost deaths per round 1.58 -> 1.81 (the circle keeps them in the knife fight longer).
- Run to run the numbers move a lot (low-health pushes per round on cs_italy 1.5 to 3.2; first hits on de_dust2 from 9 % to 36 %): the table is the sum of the runs listed.

## 3. `tf_test_ghostrebel` stages (test build, one ghost bot against a dummy)

Best of the runs (the stages are flaky when many instances share the machine: bots die before the stage starts, "args no living Rebel bot", and the fixed waits end early; each stage below passed in at least one run of the final code, also with `tf_dev_ghost_b 0` where noted):

| stage | result |
|---|---|
| `hostage last` + `check hostage hit` (AC1) | the dummy leads the last hostage 9 m away: `ghost-target ... why=hostage-hunt last=1`, `ghost-hostage ... action=swing rear=9 / 32 behind=1`, hostage 100 -> 0 in 2-3 swings, `TFROUND end winner=rebel why=last-hostage-killed` (Rebels win: the last hostage killed while Special Force led it), no punishment. ok (3 runs) |
| `hostage held` + `check hostage safe` (AC2) | a held hostage next to the target: 100 -> 100, `ghost-flash` held back (`TFBOTH holdflash`). Before the flash guard: 100 -> 88 (a ghost flashbang hurt it 3.3 m from the target). ok |
| `hostage escort` + `check hostage nohunt` (AC1) | another hostage lives: `hunts=0`, the leader is the target (the hostage lost 12 of 100 to the ghost's flashbang at the leader: a Special Force-led hostage is not protected from a flash; before the melee hold it was also hit by the knife in the line, 100 -> 0). ok |
| `ambushmove 10` (AC4) | a walking passer (147.5 u/s, looking 80 degrees away) crosses the ambusher at 4 m: `tf_dev_ghost_b 0` 0 of 2 (it never catches him), `tf_dev_ghost_b 1` **2 of 2** `ghost-ambush-hit` (the ambusher runs to where he will be). ok |
| `side none / hand / back`, `group`, `sneak`, `flank`, `freeze`, `ambush` | ok in at least one run each (first swing 160 / 163 degrees off his facing for none / hand, front for a shield on the back; wait with 2 watchers; sneak 56-72 u/s; flank throw and a 67-180 degree entry; freeze 0.2-2.1 s). `check nowait` failed in 4 of 4 runs of this session, also with `tf_dev_ghost_b 0` (the code of tf-base-460): the bot does not start its approach within the stage's window after the two watchers leave; not caused by this task, reported |
| `cf10_a` | charge, nocharge, goal, hurt, flee, spot, resume ok in the run of the final build (`still` and the first `charge` flaked in the others) |

## 4. Self-tests (final test build)

`tf_bot_selftest` 2317 passed, 0 failed (2297 at tf-base-460, +20 checks of this task: `TestGhostHostageHunt`), `tf_ghost_selftest` 157 / 0, `tf_nav_selftest` 350 / 0 (`TestNavSourcePriority` inside), `tf_navmesh_selftest` 233 / 0, `tf_hostage_selftest` 569 / 0, `tf_grenade_selftest` 184 / 0, `tf_melee_selftest` 168 / 0, `tf_npc_selftest` 374 / 0. No existing test was changed.

## 5. What is not shown

- A natural bot round almost never reaches the hostage-hunt situation (the last hostage led by a Special Force bot, or one within 5 m of the zone): 1 `hostage-hunt` choice in 62 `cs_italy` rounds, no swing; the stage is the evidence of the hunt, the pure rule `HunterPick` and the self-test the proof of the choice. No ghost bot hurt a hostage and none was punished in the bot rounds.
- Ambush kills in natural bot rounds are still 0: on the no-mission test map the Special Force bots go to the bomb sites, and only 77 of 627 ambush spot picks of the ghost bots reached their spot within 50 s in the three batches (238 `unreachable`, the rest re-picked: the bot is busy with the bomb mission's tasks, an artefact of `tf_dev_ghost_nomission` on a bomb map); the `ambushmove` stage is the evidence.
- No clips (no `record-clip` run). The last small changes (the hostage's place known while its leader is seen, kept 6 s; the 3.5 m slack of the flash hold; the melee hold for every hostage) were checked by the hostage stages and the self-tests, not by a new bot-round batch.

## 6. Real build

`scriptsuild-game.bat x64` (kind `game`) on the merged source (PrimeXT `tf-base-462`, master of `tf-base-461` merged in): GAME x64 OK; `scripts\smoke-map.bat cs_italy 60` and `de_dust2 60`: `logcheck: engine log OK (0 warnings)`, build kind game. The test build of the same source passes every self-test and hostage stage above.
