# P15ct.8 Hostages run to the rescue zone when it is safe - evidence

Own worktree (`D:\big-projects\hl-p15ct8`), own `dist`, the test build (`TF_EXPECT_KIND=test`), scratch `TF_LOADOUT_DIR` (`.tools\loadout`), `TF_NO_MOUSE=1`, `tf_weather off`, `run.bat` 1600x900 (no mouse capture, no focus steal), two game instances at a time (ports 27216 / 27316). PrimeXT branch `tf/p15ct8-safe-zone-run` from `tf-base-458`, merged with `origin/master` twice (`tf-base-461`: the hostage HP bar tasks and the ghost bots; `tf-base-462`: the ghost bots hunt led hostages) before the last runs. Raw extracts of every run are in `evidence/extract-*.txt`, the two screenshots (800x450 JPEG) beside them.

## 0. Verdict, honestly

- **Works and shown:** a hostage that nobody leads runs to a rescue zone by itself when its **hostage route** is within its reach (80 / 50 / 30 m) and it is safe (the quiet window 3 / 5 / 8 s, no Rebel seen or within 8 m, no Rebel watching the route or within 12 m of the zone, a Special Force member not seen within 20 m, never in the first 10 s of Live); it holds when it is not (`hold why=...`), takes cover (brave, neutral) or scatters (coward) when a fight or a Rebel shows up on the way, runs on when it is safe again, and a coward in hiding comes out and runs. It is rescued alone, with no frag for anybody. Stages `saferun-<trait>`, `saferun-unsafe`, `saferun-cower` and the changed `zonerun-*` pass on **cs_office and cs_italy** on the merged tree (section 2); `tf_hostage_selftest` **645 passed, 0 failed** (605 before the merge: the HP bar self-tests came with it), `tf_bot_selftest` 2297 / 0, `tf_nav_selftest` 350 / 0, `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority`).
- **A defect found and fixed on the way (cs_italy):** the cs_italy zone has no waypoint inside, so a run's goal is an approach node, and the old last stretch (`MoveTo` a point off the graph) led the hostage back to the node it stood at: **no hostage ever reached that zone alone** (the P15cq.11 open point, reproduced with the tf-base-458 DLLs: `zonerun-neutral` and `zonerun-brave` FAIL on cs_italy, section 3). The run now walks the last stretch directly (`DriveDirect`), latched, with another goal when a walk is blocked.
- **Natural 5 v 5 rounds (section 4): honest numbers.** With the installed maps the hostages stand **60 to 110 m of hostage route** from the zones, so most of the time the answer is `hold why=far`: cs_office 11 rounds after / 10 before: **6 runs started** (all from Lost hostages whose leader had died; 1 rescued alone, the others called by a Special Force member or cut off by the round end) against **0 before**; cs_italy 13 rounds after / 6 before: **0 runs** in both. The reach constants (`kRunReachBrave/Neutral/Coward` in `game_shared/tf_hostage_lost.h`, one line each) are the knob if the human wants more runs in natural rounds.
- **Not met / open:** cs_assault and cs_siege (section 5): cs_assault has **no hostage route from the hostage rooms to any rescue spot** (`stranded=4`, 59 `hold why=no-route`), so no `saferun` stage can place a run there (`--`); cs_siege `saferun-neutral` and `saferun-coward` pass, `saferun-brave` starts its run (76 m of route) but the hostage wandered for 120 s on that map's multi-floor route (the same map's hostage walking problems as in task 45). Failing stages of other tasks: section 6.

## 1. Self-tests (test build, client DLL, in every run's log)

| Tree | `tf_hostage_selftest` | `tf_bot_selftest` | `tf_nav_selftest` | `tf_navmesh_selftest` |
|---|---|---|---|---|
| this task, before the merge | 605 passed, 0 failed | 2227 / 0 | 350 / 0 | 233 / 0 |
| merged with `tf-base-461` (`M_*` runs) | 645 passed, 0 failed | 2297 / 0 | 350 / 0 | 233 / 0 |
| merged with `tf-base-462` (final; `P_*` runs: `saferun-<trait>` on cs_office, `zonerun-*` on cs_italy, all ok) | 645 passed, 0 failed | 2317 / 0 | 350 / 0 | 233 / 0 |

New: `TestRunReach`, `TestSafe`, `TestMayRun`, `TestRunReaction` (the edges of the design: the window exactly met, a Rebel at 8 m and 8.01 m, the reach exactly and 0.01 m over, 9.9 s and 10 s of Live, every control state); removed: `TestSeesZone` (approved with answer 4). `TestZoneRunReaction`, `TestLostPlan`, `TestGoesHome`, `TestHostageControl`, `TestNavSourcePriority` unchanged and passing.

## 2. The new and the changed stages (merged tree, `M_*` runs; the stage lines in `evidence/extract-M_*.txt`)

| Stage | cs_office | cs_italy |
|---|---|---|
| `saferun-brave` (far: route 99.4 / 102.1 m > 80 m: no run in 15 s, `hold why=far`; near: 73.2 / 73.9 m: run starts after 0.3 s, does not see the zone, rescued alone, no frag) | ok | ok |
| `saferun-neutral` (far 61.5 / 78.9 m > 50 m; near 47.0 / 43.4 m, starts after 0.3 s) | ok | ok |
| `saferun-coward` (far 37.8 / 43.4 m > 30 m; near 25.5 / 23.4 m, starts after 0.3 s) | ok | ok |
| `saferun-unsafe` neutral / brave / coward: `round-start` hold, `sf-near` hold (a Special Force bot in sight at 10 m, 9 s), Rebel 11 m from the zone goal (`zone` or `route` hold, 12 s), the Rebel leaves: the run starts after 0.3 to 1.2 s (limit window + 2 s), a Rebel in sight 8 m away on the way: cover (brave, neutral: phase 2-4) or scatter / wait (coward), it leaves: the run goes on after 1.1 to 8.2 s, rescued alone | ok x3 | ok x3 |
| `saferun-cower` (coward: a Rebel fires 8 m away for 3 s, it cowers; the Rebel is parked; it comes out and runs **8.7 / 8.5 s after the last shot** (window 8 s), rescued alone) | ok | ok |
| `zonerun-coward`, `-neutral`, `-brave` (changed out-of-range step: a route of reach + 5 m holds `why=far`; in range it runs and is rescued alone) | ok x3 | ok x3 |
| `zonerun-<trait> fight` (a Rebel bot fires 8 m away: cover or scatter, then the run goes on and ends in the rescue) | ok x3 | ok x3 |

Numbers of the `saferun-<trait>` runs are the stage's own lines (`far: route ... near: route ... run started after ...`). Raw lines: `extract-M_evS1_*`, `extract-M_evS2_*`, `extract-M_evZ_*`.

### Screenshots (small)

- `evidence/running-alone-cs_italy.jpg`: the hostage (neutral) running alone across the cs_italy courtyard to the zone (the magenta line is the evidence camera's route marker).
- `evidence/hiding-when-a-rebel-appears-cs_office.jpg`: the hostage crouched in cover (`cover fight=... near=rebel`) after a Rebel came into its sight on the way.

## 3. Before / after of the changed zone-run stages (tf-base-458 DLLs against this task, same stage script)

| Stage | cs_office before | cs_office after | cs_italy before | cs_italy after |
|---|---|---|---|---|
| `zonerun-coward` | ok | ok | ok | ok |
| `zonerun-neutral`, `-brave` | ok (the out-of-range step skipped: "no clear line") | ok (a route of reach + 5 m, `why=far`) | **FAIL** (run starts, never rescued: `end why=stuck` at the approach node) | ok |
| `zonerun-coward fight` | FAIL ("no clear spot in range", the P15cq.11 open point) | ok | FAIL (flags 0x2f) | ok |
| `zonerun-neutral fight`, `-brave fight` | ok | ok | `neutral fight` FAIL (0xf), `brave fight` no result (cover and resume shown, then never rescued: the 90 s ran out) | ok |

Before: `H_evZ_cs_*`, after: `M_evZ_cs_*` (`extract-H_*`, `extract-M_*`). The stage changes (section 7): out-of-range step, the Rebels parked clear of the route and zone, a 30 s wait after the fight, the coward fight spot 12 to 17 m from the zone.

## 4. Natural Default 5 v 5 bot rounds (9 bots + host, `mp_roundtime 3`, `evN5.cfg`; task 41 merged; task 42 not merged)

`before` = the tf-base-458 server and client DLLs, `after` = this task (before the merge with `tf-base-461`, which brings the hostage HP bar and ghost-bot work). Rounds counted by `TFROUND end`.

| Map | Build | Rounds | Runs started | Rescued alone | Ended (stuck / no-route / unsafe) | Rescued led by Special Force | `hold why=` counts |
|---|---|---|---|---|---|---|---|
| cs_office | before | 10 | 0 | 0 | 0 | 2 | (no such line) |
| cs_office | after | 11 | **6** (all `from lost`) | **1** | 0 | 11 | far 237, sf-near 79, round-start 48, fight 15, route 15, rebel-seen 3 |
| cs_italy | before | 6 | 0 | 0 | 0 | 0 | (no such line) |
| cs_italy | after | 13 | 0 | 0 | 0 | 0 | far 209, sf-near 48, round-start 44, fight 29, route 15, rebel-seen 16, rebel-near 1 |

The six cs_office runs: a hostage whose Special Force leader was killed (Lost) near enough to a zone (route 10 to 51 m) ran at once when it was safe; one was rescued alone (`rescue ... why=zone-run`, round summary `zone-runs-last-round=1 alone=1`), in the others a Special Force member called it on the way (it then followed strictly and was rescued led) or the round ended. The round summary line counts `started`, `alone`, `unsafe` (a run that did not end in the rescue: killed, stuck, no route, taken by a Rebel) and `hid` (took cover or scattered). **No target rate was set** (the description asks for counts per map): the numbers show that the stages work and that the natural cause is rare with the 80 / 50 / 30 m reach (every `far` is a hostage whose nearest zone is farther by route than its reach).

**AC9 cost** (test build, `TFHOSTAGE zone-run-cost` per round, the zone-run code of all hostages): cs_office 12 rounds, worst frame **1009 us**, median of the worst frames 486 us, average call 0 to 7 us; cs_italy 11 rounds, worst frame **802 us**, median 300 us, average call 0 to 4 us (about 3500 calls a round). No spike: at most 1 ms in one frame, a 5 v 5 round otherwise runs the code in microseconds. The route searches are capped (one per hostage per 2 s, two per frame).

## 5. cs_assault and cs_siege (`saferun-<trait>`)

- **cs_assault: `--`.** `TFHOSTAGE stranding map=cs_assault hostages=4 stranded=4`: no hostage route from the hostage rooms to a rescue spot exists in the graph a hostage walks (the 25 m vault of task 45); the hostages log `hold why=no-route` (59 in the run) and `far`; the stage finds no spot and its first stage ends with the hostage gone (a round change), so there is no stage result to show.
- **cs_siege:** `saferun-neutral` ok (far 56.2 m, near 46.3 m, started after 0.4 s, rescued alone), `saferun-coward` ok (far 50.1 m, near 26.6 m, 0.4 s), `saferun-brave` FAIL: the run starts (route 76.1 m, 0.3 s, no zone in sight) but the hostage wanders over the floors of that route for 120 s (flat distance to the goal 920 to 1290 u) and is never rescued. That is the hostage walking on cs_siege (task 45's evidence has the same stalls), not the run rule; no change made.

## 6. Stages of other tasks that fail in this environment (all are on the coordinator's list or fail the same way with the tf-base-458 DLLs)

| Stage | Map | Here | tf-base-458 DLLs |
|---|---|---|---|
| `call-coward` crosshair | cs_office | FAIL (flake) | on the list |
| `lost-coward`, `lost-brave` ("the hostage died or is gone: a new round started") | cs_office | FAIL (every run; `lost-neutral` ok) | **FAIL the same** (`H_evR3_cs_office`) |
| `blocked-hostage` | cs_office | ok on the merged tree, FAIL in one earlier run | FAIL |
| `link-jump` | cs_office | FAIL | on the list |
| `strict-fight`, `strict-jump` (AC4 lag cells) | cs_office | FAIL | on the list |
| `gunfight-coward` (`hasCover=0`) | cs_italy | FAIL | **FAIL the same** (`H_evR2_cs_italy`; also task 45's evidence) |

Every other stage of `evR1`, `evR2`, `evR3`, `evR4`, `evB`, `evJ` passed on both maps (`extract-F_*`, pre-merge tree; `evR3` office and `evR2` italy again on the merged tree: `extract-M_evR3_*`, `extract-M_evR2_*`).

## 7. Tests changed against the design (to show the human)

1. `client/tf_hostage_selftest.cpp` `TestSeesZone` **removed** (approved with answer 4), replaced by `TestRunReach`, `TestSafe`, `TestMayRun`, `TestRunReaction`.
2. `tf_test_hostage zonerun-<trait> [fight]`: the out-of-range step places the hostage at a route of reach + 5 m (`hold why=far`; `--` when the map has no such spot); the Rebels are parked clear of the route and the zone before the in-range step and again after the fight (a Rebel left 8 m away keeps the hostage in cover by design); the wait for the run to go on after the fight is 30 s (it was 12 s: the coward's window is 8 s); the stage waits for 10.5 s of Live; the coward's fight spot is 12 to 17 m from the zone (7 to 9.4 m: a scattering coward ran into the zone and was rescued before the run could "go on"); and a coward rescued while scattering into the zone counts the run-goes-on and lean checks as not observable (noted in the stage line).
3. Set-up only: `Prepare()` sets the test cvar `tf_dev_hostage_zonerun 0` so a hostage does not run off to a zone while another stage pins other behaviour; the zone-run stages set it back. `tf_hostage_server::ZoneRunOn` is always true in the real game.

## 8. Real-build smoke (final merged source)

`scripts\build-game.bat x64 game` on the merged source (clean real build, `BUILD_KIND.txt` = `game`), then `scripts\smoke-map.bat cs_office 60` with `TF_LOADOUT_DIR` set: `smoke-map: build kind=game`, `logcheck: engine log OK (0 warnings)` (the quiet `engine.log` holds the game start and no `Host_Error`, `Sys_Error` or crash line); exit code 0. The real game compiles none of the test code (`ZoneRunOn` is `true`, no `tf_dev_*` cvar, no `zone-run-cost` line, no `TFHOSTAGETEST` line); the `TFHOSTAGE zone-run ... hold/start` and round summary lines are in both builds.
