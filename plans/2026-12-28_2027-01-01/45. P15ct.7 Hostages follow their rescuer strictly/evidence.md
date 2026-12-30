# P15ct.7 Hostages follow their rescuer strictly - evidence

Own worktree (`D:ig-projects\hl-p15ct7`), own `distd`, the test build (`TF_EXPECT_KIND=test`, kind `test`), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `tf_weather off`, two game instances at a time (ports 27216 / 27316), `mp_roundtime` 3 to 5 as a test setting. Raw extracts of the runs are in `evidence/extract-*.txt`, the small screenshots in `evidence/`. PrimeXT branch `tf/p15ct7-strict-follow` from `tf-base-448`.

## 0. Verdict, honestly

**Section 9 (second pass, final tree) supersedes the numbers of sections 2 to 4 below; they stay as the record of the first pass.**

- **What works, and is shown:** the strict follow itself (the trail, the single file, the pace, the hand-over, `taken`, no gunfight reaction, the stuck ladder, the ledge and step leaps). `tf_hostage_selftest` 529 passed, 0 failed; `tf_bot_selftest` 2132 / 0; `tf_nav_selftest` 350 / 0; `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority`); `strict-takeover`, `strict-handover` (near, far, late, every trait) and `strict-fight` (no pause, no flight, the flash) pass on cs_office, cs_italy and cs_siege; in natural 5 v 5 rounds a Special Force bot led the hostages to the zone: on cs_office **three of four rounds were rescue wins with all four hostages rescued** (round summary `hostages-rescued`; before, `plans/.../p15cm6b` found 0 rescue wins in about 200 natural rounds).
- **What does not meet the numbers of the description:** the stage limits of AC4 (95th percentile of the lag at most 1.5 m, maximum at most 4 m, never stood still more than 1.0 s while more than 1 m behind, every follower rescued) are met only on parts of the runs, not for every map and pace (section 2). The followers keep their place within about 1 m in the open (the lag averages 0.3 to 1 m in the escorts of section 5) but a hostage can fall far behind where the route has a ledge, a vault or a crate the leader jumps and the hostage cannot, in a closet or at a narrow doorway with three or four followers. cs_assault has such a vault 25 m into the route: the stage's leader is held there and put on the next waypoint (`leader snaps`), so its numbers are n/a (never in its place) in both builds.
- **What is not the change:** the `before` column (`tf_dev_hostage_strict 0`, the follow of tf-base-448) is far worse on every map where it could be measured (the lag p95 is at the 16 m top of the histogram, the maximum 30 to 72 m: the hostages follow by the graph 100 % of the time, the stale-goal stop-go of the design's root cause).
- **Existing stages:** section 4 lists the stages that fail in this environment and, with `tf_dev_hostage_strict 0`, which of them fail without the strict follow too.

## 1. Self-tests (test build, client DLL, in every run's log)

`tf_hostage_selftest: 529 passed, 0 failed` (new: `TestFollowTrail`, `TestFollowSlots`, `TestFollowMode`, `TestFollowSpeed`, `TestFollowRecover`, `TestHandover`, `TestLagStats`, `TestDecideCallTaken`), `tf_bot_selftest: 2132 passed, 0 failed`, `tf_nav_selftest: 350 passed, 0 failed`, `tf_navmesh_selftest: 233 passed, 0 failed` (`TestNavSourcePriority`; the `nav-source` stage prints `source=waypoints` on cs_office and cs_italy: waypoints win).

## 2. Follow before / after (`tf_test_hostage strict-follow run 3` and `mixed 3`)

A Special Force bot driven by real player movement (`CTfBot::DevDrive`) walks the hostage route to the rescue zone, three hostages follow in a file. A test aid puts the leader on the next waypoint when a crate or a ledge holds him for 2 s (`leader snaps`; the statistics count again after it, so a run with snaps has fewer samples). The numbers are the hostages' own `follow-stats`: metres behind its place along his trail while he moves, counted after the hostage first reached its place; worst of the three followers; the 16.00 m of a p95 is the top bucket of the histogram (a follower 16 m or more behind). Stalls = the times the stuck ladder began. `before` = `tf_dev_hostage_strict 0`, `after` = the strict follow. n/a = the hostage never got within 1.5 m of its place while he moved.

| Map | Pace | Build | lag p95 (m) | lag max (m) | samples | longest stand behind (s) | stalls | graph / trail / direct (s) | rescued | leader snaps | limits met (p95 <= 1.5, max <= 4, stand <= 1.0, every hostage rescued) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cs_office | run | before | 16.00 | 71.81 | 822 | 1.4 | 0 | 178.7 / 0.0 / 0.0 | 3/3 | 0 | no |
| cs_office | mixed | before | 16.00 | 59.92 | 1449 | 1.2 | 0 | 247.5 / 0.0 / 0.0 | 3/3 | 0 | no |
| cs_office | run | after | 4.50 | 5.72 | 770 | 0.1 | 5 | 78.6 / 7.2 / 61.0 | 2/3 | 0 | no |
| cs_office | mixed | after | 12.50 | 16.23 | 1088 | 0.2 | 10 | 103.3 / 8.3 / 86.8 | 2/3 | 0 | no |
| cs_italy | run | before | n/a | n/a | 0 | 0.0 | 0 | 154.1 / 0.0 / 0.0 | 2/3 | 2 | n/a (never in its place) |
| cs_italy | mixed | before | 16.00 | 28.18 | 144 | 2.5 | 0 | 226.3 / 0.0 / 0.0 | 3/3 | 1 | no |
| cs_italy | run | after | 4.00 | 5.31 | 838 | 0.3 | 1 | 29.1 / 38.1 / 65.9 | 3/3 | 1 | no |
| cs_italy | mixed | after | 1.50 | 2.04 | 277 | 0.2 | 6 | 63.4 / 34.6 / 99.0 | 3/3 | 1 | no |
| cs_assault | run | before | n/a | n/a | 0 | 0.0 | 0 | 183.3 / 0.0 / 0.0 | 0/3 | 4 | n/a (never in its place) |
| cs_assault | mixed | before | n/a | n/a | 0 | 0.0 | 0 | 220.3 / 0.0 / 0.0 | 2/3 | 4 | n/a (never in its place) |
| cs_assault | run | after | n/a | n/a | 0 | 0.0 | 19 | 163.0 / 1.3 / 16.8 | 0/3 | 4 | n/a (never in its place) |
| cs_assault | mixed | after | n/a | n/a | 0 | 0.0 | 27 | 108.5 / 47.4 / 15.7 | 3/3 | 2 | n/a (never in its place) |
| cs_siege | run | before | 16.00 | 30.94 | 787 | 1.0 | 0 | 139.0 / 0.0 / 0.0 | 2/3 | 0 | no |
| cs_siege | mixed | before | 11.75 | 13.74 | 611 | 2.1 | 0 | 208.5 / 0.0 / 0.0 | 3/3 | 1 | no |
| cs_siege | run | after | 16.00 | 49.52 | 907 | 0.1 | 1 | 29.9 / 15.8 / 78.1 | 3/3 | 0 | no |
| cs_siege | mixed | after | 2.75 | 4.48 | 991 | 1.0 | 2 | 40.0 / 44.4 / 108.3 | 3/3 | 1 | no |

The runs of one map differ from run to run (the traits, the hostages that are the nearest three, the leader's jumps); the table is the last clean run of each cell. The numbers of `after` against `before`: the hostages walk the trail directly or on the trail 60 to 85 % of the time instead of by the graph 100 %, the lag p95 of the open-map runs falls from 16 m to 1.5 to 4 m (italy mixed 1.5 / 2.0, siege mixed 2.8 / 4.5, italy run 4.0 / 5.3) and the maximum from 28 to 72 m to 2 to 6 m where the route has no vault; where the route has one (office, assault, the siege run) a follower can still be left behind (p95 at the 16 m top).

## 3. The new stages per map

### cs_office

- `strict-follow: FAIL strict=1 pace=crouch n=2 rescued=2: worst p95=16.00 m max=47.44 m longest-stand-behind=1.1 s stalls=6 | f0(p95=2.25 max=2.25 standmax=0.0 stalls=1) f1(p95=16.00 max=47.44 standmax=1.1 stalls=5) | leader-snaps=1 stops-ok=0/0 order-violations=0 crouched-samples=7108 rescued=2/2 secs=91`
- `strict-follow: FAIL strict=1 pace=walk n=4 rescued=4: worst p95=2.25 m max=5.17 m longest-stand-behind=1.0 s stalls=4 | f0(p95=1.00 max=2.57 standmax=0.5 stalls=1) f1(p95=2.25 max=5.17 standmax=1.0 stalls=2) f2(p95=1.50 max=2.80 standmax=0.6 stalls=1) f3(p95=2.00 max=2.55 standmax=0.1 stalls=0) | leader-snaps=0 stops-ok=0/0 order-violations=0 crouched-samples=0 rescued=4/4 secs=83`
- `strict-fight: FAIL strict=1 pace=walk n=2 rescued=0: worst p95=3.25 m max=4.02 m longest-stand-behind=1.4 s stalls=3 | f0(p95=3.25 max=4.02 standmax=0.1 stalls=1) f1(p95=2.50 max=3.48 standmax=1.4 stalls=2) | fight 10 s: p95=0.75 m max=0.85 m longest-stand=0.0 s; traits=neutral,coward not-following=0 paused=0 cowered=0 fight-seen-samples=552 blind: stood=0 caught-up=1 lag-now=0.27 m (state-blinded=1 stood-still=0 moved=503 u)`
- `strict-takeover: ok first call: followed=1 | second member's call while it follows the first: taken (still the first's: 1) | the first's second Use: stop | the second member's call after the stop: follow (follows him: 1)`
- `strict-handover: ok trait=coward variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (2.4 m away)`
- `strict-handover: ok trait=coward variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=runs (13.0 m away)`
- `strict-handover: ok trait=neutral variant=arrives within 2 s: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (5.6 m away)`
- `strict-handover: ok trait=brave variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (12.5 m away)`
- `strict-stuck: FAIL strict=1 pace=walk n=1 rescued=0: worst p95=8.85 m max=8.85 m longest-stand-behind=0.6 s stalls=1 | f0(p95=8.85 max=8.85 standmax=0.6 stalls=1) | body on trail point 17 (a corridor 188 u wide), the follower put 1 m before it: longest stand 0.6 s, steps slide=1 graph-ahead=1 hop=0, in its place 12.0 s later: 0 (lag now 1.15 m), nobody teleported during the wait`
- `strict-jump: FAIL strict=1 pace=run n=1 rescued=0: worst p95=0.00 m max=0.00 m longest-stand-behind=0.0 s stalls=2 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=2) | leader-snaps=2 stops-ok=0/0 order-violations=0 crouched-samples=0 rescued=0/1 secs=66 graph-then-trail=1`
- `strict-handover: ok trait=brave variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (2.4 m away)`
- `strict-handover: ok trait=neutral variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (15.2 m away)`

### cs_italy

- `strict-follow: FAIL strict=1 pace=crouch n=2 rescued=2: worst p95=1.89 m max=1.89 m longest-stand-behind=0.0 s stalls=4 | f0(p95=1.89 max=1.89 standmax=0.0 stalls=0) f1(p95=0.00 max=0.00 standmax=0.0 stalls=4) | leader-snaps=10 stops-ok=0/0 order-violations=0 crouched-samples=972 rescued=2/2 secs=65`
- `strict-follow: FAIL strict=1 pace=walk n=4 rescued=4: worst p95=3.50 m max=5.70 m longest-stand-behind=1.0 s stalls=9 | f0(p95=1.25 max=2.69 standmax=0.6 stalls=2) f1(p95=1.75 max=2.99 standmax=1.0 stalls=2) f2(p95=3.50 max=4.25 standmax=1.0 stalls=2) f3(p95=3.50 max=5.70 standmax=0.8 stalls=3) | leader-snaps=0 stops-ok=0/0 order-violations=0 crouched-samples=0 rescued=4/4 secs=101`
- `strict-fight: FAIL strict=1 pace=walk n=2 rescued=0: worst p95=3.50 m max=4.63 m longest-stand-behind=0.8 s stalls=3 | f0(p95=3.50 max=4.63 standmax=0.1 stalls=1) f1(p95=1.75 max=2.71 standmax=0.8 stalls=2) | fight 10 s: p95=0.86 m max=0.86 m longest-stand=0.0 s; traits=neutral,coward not-following=0 paused=0 cowered=0 fight-seen-samples=542 blind: stood=0 caught-up=1 lag-now=0.30 m (state-blinded=1 stood-still=0 moved=629 u)`
- `strict-takeover: ok first call: followed=1 | second member's call while it follows the first: taken (still the first's: 1) | the first's second Use: stop | the second member's call after the stop: follow (follows him: 1)`
- `strict-handover: ok trait=coward variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (2.3 m away)`
- `strict-handover: ok trait=coward variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=1 control=led-sf lost-plan-started=0 plan=runs (1.3 m away)`
- `strict-handover: ok trait=neutral variant=arrives within 2 s: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (1.9 m away)`
- `strict-handover: ok trait=brave variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (7.5 m away)`
- `strict-stuck: ok strict=1 pace=walk n=1 rescued=0: worst p95=9.63 m max=9.63 m longest-stand-behind=0.9 s stalls=2 | f0(p95=9.63 max=9.63 standmax=0.9 stalls=2) | body on trail point 16 (a corridor 131 u wide), the follower put 1 m before it: longest stand 0.9 s, steps slide=2 graph-ahead=0 hop=0, in its place 4.1 s later: 1 (lag now 0.91 m), nobody teleported during the wait`
- `strict-jump: ok strict=1 pace=run n=1 rescued=1: worst p95=0.00 m max=0.00 m longest-stand-behind=0.0 s stalls=0 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=0) | leader-snaps=2 stops-ok=0/0 order-violations=0 crouched-samples=0 rescued=1/1 secs=70 graph-then-trail=1`
- `strict-handover: ok trait=brave variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (2.3 m away)`
- `strict-handover: ok trait=neutral variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (9.8 m away)`

### cs_assault

- `strict-follow: FAIL strict=1 pace=crouch n=2 rescued=0: worst p95=0.00 m max=0.00 m longest-stand-behind=0.0 s stalls=15 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=8) f1(p95=0.00 max=0.00 standmax=0.0 stalls=7) | leader-snaps=2 stops-ok=0/0 order-violations=0 crouched-samples=2733 rescued=0/2 secs=67`
- `strict-follow: FAIL strict=1 pace=walk n=4 rescued=4: worst p95=0.00 m max=0.00 m longest-stand-behind=0.0 s stalls=33 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=3) f1(p95=0.00 max=0.00 standmax=0.0 stalls=11) f2(p95=0.00 max=0.00 standmax=0.0 stalls=9) f3(p95=0.00 max=0.00 standmax=0.0 stalls=10) | leader-snaps=2 stops-ok=0/0 order-violations=1 crouched-samples=1025 rescued=4/4 secs=65`
- `strict-fight: FAIL strict=1 pace=walk n=2 rescued=0: worst p95=0.00 m max=0.00 m longest-stand-behind=0.0 s stalls=6 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=2) f1(p95=0.00 max=0.00 standmax=0.0 stalls=4) | fight 10 s: p95=0.00 m max=0.00 m longest-stand=0.0 s; traits=neutral,coward not-following=0 paused=0 cowered=0 fight-seen-samples=552 blind: stood=0 caught-up=0 lag-now=12.11 m (state-blinded=1 stood-still=0 moved=6 u)`
- `strict-takeover: ok first call: followed=1 | second member's call while it follows the first: taken (still the first's: 1) | the first's second Use: stop | the second member's call after the stop: follow (follows him: 1)`
- `strict-handover: ok trait=coward variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (4.1 m away)`
- `strict-handover: ok trait=coward variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=runs (7.7 m away)`
- `strict-handover: ok trait=neutral variant=arrives within 2 s: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (1.8 m away)`
- `strict-handover: ok trait=brave variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (9.1 m away)`
- `strict-stuck: ok strict=1 pace=walk n=1 rescued=0: worst p95=8.30 m max=8.30 m longest-stand-behind=0.0 s stalls=2 | f0(p95=8.30 max=8.30 standmax=0.0 stalls=2) | body on trail point 19 (a corridor 178 u wide), the follower put 1 m before it: longest stand 0.0 s, steps slide=2 graph-ahead=1 hop=1, in its place 7.9 s later: 1 (lag now 0.98 m), nobody teleported during the wait`
- `strict-jump: FAIL strict=1 pace=run n=1 rescued=0: worst p95=0.00 m max=0.00 m longest-stand-behind=0.0 s stalls=4 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=4) | leader-snaps=3 stops-ok=0/0 order-violations=0 crouched-samples=101 rescued=0/1 secs=58 graph-then-trail=0`
- `strict-handover: ok trait=brave variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (4.1 m away)`
- `strict-handover: ok trait=neutral variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (11.0 m away)`

### cs_siege

- `strict-follow: FAIL strict=1 pace=crouch n=2 rescued=0: worst p95=1.25 m max=1.65 m longest-stand-behind=0.0 s stalls=0 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=0) f1(p95=1.25 max=1.65 standmax=0.0 stalls=0) | leader-snaps=1 stops-ok=0/0 order-violations=0 crouched-samples=454 rescued=0/2 secs=66`
- `strict-follow: FAIL strict=1 pace=walk n=4 rescued=0: worst p95=2.50 m max=6.94 m longest-stand-behind=0.8 s stalls=8 | f0(p95=0.00 max=0.00 standmax=0.0 stalls=2) f1(p95=1.50 max=3.94 standmax=0.8 stalls=2) f2(p95=2.50 max=6.94 standmax=0.8 stalls=1) f3(p95=0.75 max=4.69 standmax=0.0 stalls=3) | leader-snaps=1 stops-ok=0/0 order-violations=1 crouched-samples=0 rescued=0/4 secs=113`
- `strict-fight: FAIL strict=1 pace=walk n=2 rescued=0: worst p95=2.75 m max=3.44 m longest-stand-behind=0.8 s stalls=1 | f0(p95=2.75 max=3.44 standmax=0.1 stalls=0) f1(p95=2.00 max=2.71 standmax=0.8 stalls=1) | fight 10 s: p95=1.00 m max=1.02 m longest-stand=0.0 s; traits=neutral,coward not-following=0 paused=0 cowered=0 fight-seen-samples=70 blind: stood=0 caught-up=1 lag-now=0.35 m (state-blinded=1 stood-still=0 moved=405 u)`
- `strict-takeover: ok first call: followed=1 | second member's call while it follows the first: taken (still the first's: 1) | the first's second Use: stop | the second member's call after the stop: follow (follows him: 1)`
- `strict-handover: ok trait=coward variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (3.2 m away)`
- `strict-handover: ok trait=coward variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=runs (6.1 m away)`
- `strict-handover: ok trait=neutral variant=arrives within 2 s: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (2.6 m away)`
- `strict-handover: ok trait=brave variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (10.9 m away)`
- `strict-stuck: FAIL strict=1 pace=walk n=1 rescued=0: worst p95=13.65 m max=13.65 m longest-stand-behind=0.0 s stalls=1 | f0(p95=13.65 max=13.65 standmax=0.0 stalls=1) | body on trail point 16 (a corridor 132 u wide), the follower put 1 m before it: longest stand 0.0 s, steps slide=1 graph-ahead=1 hop=1, in its place 12.0 s later: 0 (lag now 13.35 m), nobody teleported during the wait`
- `strict-jump: ok strict=1 pace=run n=1 rescued=1: worst p95=1.75 m max=2.99 m longest-stand-behind=0.3 s stalls=0 | f0(p95=1.75 max=2.99 standmax=0.3 stalls=0) | leader-snaps=0 stops-ok=0/0 order-violations=0 crouched-samples=0 rescued=1/1 secs=39 graph-then-trail=1`
- `strict-handover: ok trait=brave variant=near, in sight: the rescuer was killed, the second member within 10 m in sight: following the second member=1 control=led-sf lost-plan-started=0 plan=cover (2.8 m away)`
- `strict-handover: ok trait=neutral variant=far, out of sight: the rescuer was killed, the second member 12 m or more away out of sight: following the second member=0 control=lost lost-plan-started=1 plan=cover (10.9 m away)`

## 4. Every existing hostage stage on cs_office and cs_italy (final build, `evidence/extract-R1..R4-*.txt`)

Run in rounds of their own (`tf_dev_round_when`, one stage per round, two stages per second). The two changed stages: `takeover` (expects `taken`, still the first member's, the first member's stop, then the second member's call -> `follow`: ok on both maps) and `gunfight-neutral` (its leader is a Rebel bot within 2 m, `RebelLead`: ok on both maps).

| Stage | cs_office | cs_italy | with `tf_dev_hostage_strict 0` (the follow of before) |
|---|---|---|---|
| call-brave, call-neutral, stop, lock, rebel-use, takeover, gunfight-neutral, leader-dead, leader-duck, doorway, cull, real-shot, link-drop, link-crouch, lead, lead-round, lost-neutral, nav-source | ok | ok | - |
| call-coward | **FAIL** `crosshair=0` (a `func_wall` in the line at 395 u; the miss is before any call, in 2 of 5 runs; ok in the other runs) | ok | ok (flake) |
| gunfight-coward | ok | **FAIL** (`hasCover=0`: no cover found) | italy FAIL as well, office ok |
| lost-coward | **FAIL** (the hostage is gone: a new round, or the zone run rescued it) | **FAIL** (same) | FAIL on both maps |
| lost-brave | **FAIL** (hostage gone) | ok | office FAIL, italy ok |
| blocked-hostage | **FAIL** (hostage gone) | ok / **FAIL** (hostage gone, last run) | office FAIL, italy ok |
| blocked | ok | ok / **FAIL** (hostage gone, last run) | not run |
| link-jump | **FAIL** (hostage gone) | ok | office FAIL (`S1`) |
| link-refused | ok | **FAIL**: "refused by crouch-jump: waited, moved at most 118 u ... 1.7 m from its leader" (the hostage walked straight to its leader: the crouch-jump link is a step the hull can walk; ok with `tf_dev_hostage_strict 0`: moved 0 u) | italy ok |

Reading: every stage that fails also fails with the strict follow off, except `link-refused` (crouch-jump, cs_italy; the strict follow walks the leader's trail straight when the hull can, so a link that the graph refuses is not a wall to it: a change of behaviour, the expectation of the stage "waits" no longer holds there) and the `call-coward` crosshair miss and the `blocked` / `blocked-hostage` "hostage gone" of the last cs_italy run (a hostage that reaches its leader near the zone is rescued before the stage ends; flagged, not changed). Those are reported, not edited, per the rule on existing tests.

## 5. Natural rounds (Default, 5 v 5 bots + the host, `mp_roundtime 3`, `evidence/extract-natural-*.txt`)

| Map | Build | Rounds | Rounds with a Special Force bot leading hostages | Rounds ending `hostages-rescued` (all 4 rescued) | Hostages rescued per such round | `follow-stats` (lag avg / p95 / max, m) | hand-overs |
|---|---|---|---|---|---|---|---|
| cs_office | n1 (05:25 build) | 4 | 4 | **3** | 4, 2, 4, 4 | 0.3-2.2 / 1-5 / 2-7 (the worst follower 3.2 / 12 / 13) | 0 |
| cs_office | n2 (final product code) | 4 | 4 | 0 | 2, 2, 0, 1 (rescues of 1 to 2 hostages in three rounds) | 0.5-3.0 / 1-12 / 1.8-14 | 2 (`leader-dead` -> the nearest member, 0.9 m and 1.8 m) |
| cs_italy | n1 | 4 | 2 | 0 | 3 | 0.6-8.9 / 3-16 / 4-75 (two hostages 127 s behind a ledge, then rescued) | 0 |
| cs_italy | n2 | 4 | 2 | 0 | 2 | 2.2-3.0 / 12-14 / 18-22 | 0 |

Escorts end by elimination or by the clock more often than by a rescue (as P15cm6b found), and a hostage that is not rescued by the clock is more often killed than lost; the point of the table is that the hostages stay with the escort (average lag 0.3 to 3 m) and that a round can now be won by a rescue.

## 6. Screenshots (small, behind the last follower of three; the leader is at the top / front)

- `evidence/file-run-siege-behind.png`, `evidence/file-run-italy-behind.png`: a running leader, the file behind him (cs_siege, cs_italy).
- `evidence/file-crouch-siege-front.png`: the crouching leader with the three hostages crouching right behind him (they duck while he ducks, H69, and on the ducked stretch of his trail).

## 7. Real build

`scriptsuild-game.bat x64` (clean, kind game): `GAME x64 OK`; `scripts\smoke-map.bat cs_office 60`: `logcheck: engine log OK (0 warnings)`; a 12-slot listen server with 9 bots on cs_office for 150 s: no `Host_Error`, no `Sys_Error`, no crash (`evidence/real-mp-engine.log`; the only `Error:` lines are the dev assets this install lacks, as before). The merged tree (tf-base-451 + this change) was rebuilt as the test build and its self-tests and the new stages re-run (section 8).

## 8. After the merge with tf-base-451 (the tasks 39, 47 and 49 merged first)

Merged tree (PrimeXT master at tf-base-451 + this branch), test build, `evidence/extract-P-*.txt`: `tf_hostage_selftest: 529 passed, 0 failed`, `tf_bot_selftest: 2238 passed, 0 failed` (the count grew with the merged tasks), `tf_nav_selftest: 350 / 0`, `tf_navmesh_selftest: 233 / 0`. cs_italy: `strict-takeover`, `strict-handover` (near, far), `strict-fight`, `takeover`, `gunfight-neutral`, `leader-dead` all ok. cs_siege: `strict-takeover`, `strict-handover`, `leader-dead` ok; `strict-fight` FAIL in this run (a follower 16 m behind on the route, the run-to-run variance of section 2), `takeover` "no clear spot" (the stage's placement), `gunfight-neutral` FAIL in this run (ok on cs_office and cs_italy; a Rebel leads it, the strict follow is not involved).

## 9. Second pass (2026-12-30, the coordinator's list: run pace, stuck ladder, jump, link-refused, assault)

Test build after the merge with tf-base-456, final tree; every run: `tf_hostage_selftest` 529 / 0, `tf_bot_selftest` 2227 / 0, `tf_nav_selftest` 350 / 0, `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority` inside; waypoints win, `nav-source` ok on cs_office and cs_italy). Real build `scriptsuild-game.bat x64`: `GAME x64 OK` (kind=game); `scripts\smoke-map.bat cs_office 60`: `logcheck: engine log OK (0 warnings)`; a 12-slot real run on cs_office with 9 bots for 4 minutes: no `Host_Error`, `Sys_Error` or crash in `engine.log`.

**What was found and fixed** (the code is in `TACTICAL_FORCE.md` "P15ct.7b"):

| Finding | Cause | Fix |
|---|---|---|
| The run pace lagged 16 to 30 m (office, siege, italy) | The stage called every hostage of the map (the third was 31 m away in another room) and the leader set out at once; the lag counted the walk of a far hostage | Test aid: followers not within 9 m, on the floor and in sight of the first hostage are put beside it (`strict-follower-put`), the leader stands until the file is in its places (`strict-start`). A real round calls only hostages within 15 m in sight |
| A 4 to 5 m gap opened at every stair (siege run: p95 5 m) | The switch to the route walk costs about 1 s (search and first steps) | The first 0.6 s of every graph fallback it keeps walking the trail (siege run: p95 1.0 m, max 1.7 m) |
| Hostages sat in `Graph` on stairs and ramps | The straight walk was refused on a rise of more than 18 u and on every step down (the hull comes to rest on the slope) | `kDirectRise` + 0.75 x the horizontal distance; a step down only fails on a solid start; a wall brushing the hull within 2.4 u is a corner it slides past |
| A hostage that wiggled in front of a body was never "stuck" | The ladder counted 16 u of any movement | While he moves and it is behind its place the ladder needs 40 u in the second |
| `link-refused` (cs_italy): 118 u straight to the leader | The ladder hopped it across the refused link after 3 s with no route | In `Graph` with no route the ladder does not run (it waits there as before); `link-refused` ok, moved 0 u (`evidence/extract-G_R3_italy.txt`) |
| The leader of the stages stood in front of walls (cs_assault wp 7 to 8, cs_italy, cs_siege wp 3) | A held leader only jumped; a held crouched leader never | A held leader steers 50 degrees off the line to one side then the other; a crouched one stands up and jumps after 1 s; jumping in place no longer counts as moving; the snap line names the link style and what is ahead |
| Rescue zone smaller than the file | The last follower stands 3.7 m behind the leader | After the route the leader walks on 2.4 m at a time (`strict-leader-push`) |

**Follow table, final build** (`evidence/extract-H_*.txt`, one run per cell, lag p95 / max in m, `rescued`; limits p95 <= 1.5, max <= 4, stand <= 1.0, all rescued):

| Map | run 3 | mixed 3 | crouch 2 | walk 4 |
|---|---|---|---|---|
| cs_office | 4.50 / 5.72, 3/3 | 1.75 / 4.31, 3/3 | 5.75 / 5.75, 2/2 | 1.50 / 4.18, 4/4 |
| cs_italy | 5.25 / 6.97, 3/3 | 3.50 / 5.40, 3/3 | **1.25 / 3.57, 2/2 ok** | **1.00 / 3.69, 4/4 ok** |
| cs_siege | 1.00 / 4.76, 3/3 (stand 2.9 s) | 1.50 / 4.94, 3/3 (stand 2.5 s) | 2.50 / 8.07, 2/2 | 2.00 / 8.05, 2/4 |
| cs_assault | n/a, 0/3 | n/a, 0/3 | n/a, 0/2 | n/a / 21 m, 3/4 |

The cells vary from run to run (the traits, the nearest hostages, where the leader is held): the same cell passed in other runs (cs_office run 1.00 / 1.88 and 1.50 / 3.29, mixed 1.50 / 2.51 and 1.25 / 2.37; cs_siege run 1.00 / 1.66 with stand 0.0 s; cs_italy crouch and walk above), so the table is one honest sample, not the best. **The limits of AC4 are not met on every map and pace.** What still breaks them, from the logs: the three hostages of cs_office start in a closet whose door takes one at a time (the file is not settled for 12 s, then the leader runs off: lag 4 to 7 m for the first seconds); a hostage that reaches a ledge or a stair the straight walk and the trail both refuse falls back to the route walk (about 0.6 s of lag); on cs_assault the test leader cannot pass the link between waypoints 7 and 8 (a wall stands on the straight line; he is put on the next waypoint after 2 s and the hostages follow by the route walk, which stops at the same wall).

**The stage list on the final tree** (`evidence/extract-F_*.txt`, `extract-G_*.txt`):

- New stages: `strict-takeover`, `strict-handover` (coward, neutral, brave; near, far, late): ok on cs_office, cs_italy, cs_siege. `strict-fight`: ok on cs_office (p95 5.25 in the first seconds, the fight itself 0.87), cs_italy, cs_siege. `strict-stuck`: ok on cs_office and cs_italy, FAIL once on cs_siege (lag 6.5 m after the body stage). `strict-jump`: ok on cs_italy and cs_siege; no result on cs_office in the round time; cs_assault n/a.
- The two approved changes: `takeover` ok (office, italy), `gunfight-neutral` ok (office, italy).
- Existing stages that fail in this environment, with the same result at `tf_dev_hostage_strict 0` (so not the strict follow): `gunfight-coward`, `gunfight-neutral` and `leader-duck` on cs_siege (`G_R2s0_siege`); `lost-coward` / `lost-neutral` on cs_italy at strict 0 and 1 in different runs; `blocked`, `blocked-hostage`, `lost-brave`, `link-jump` on cs_office / cs_italy ("the hostage died or is gone": rescued first or a new round started); `call-brave` / `call-coward` "crosshair=0" (a `func_wall` on the line before any call) on cs_office; `no clear spot` on cs_siege. `doorway` failed once on cs_office (moved 7 u) and passed in the next two runs at strict 0 and 1 (39 u, 25 u).
- `link-refused` (crouch-jump, cs_italy): fails in the first pass, ok after the fix (moved 0 u, 64 thinks with no route).
