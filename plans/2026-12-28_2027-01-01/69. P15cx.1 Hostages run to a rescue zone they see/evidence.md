# 69. P15cx.1 Hostages run to a rescue zone they see - evidence (short, measured, honest)

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, `TF_NO_MOUSE=1`, the worktree's own dist (a copy of the main dist; never `dist\x64` of the main checkout).
Fork branch `tf/p15cx1-zone-run-sight`. The cfgs and extracts are in `evidence/` (`stages_cs_office.cfg`, `stages_cs_italy.cfg`, `natural.cfg`, `stages_results_*.txt`, `natural_before_*.txt`, `natural_after_*.txt`, `selftest.txt`).

## Self-tests (AC10)

`tf_hostage_selftest`: 618 passed, 0 failed (`TestRunReach`, `TestSafe`, `TestMayRun` rewritten as `TestSeeReach`, `TestSafe`, `TestMayRun`; new `TestAfterRunAhead`; the control-table test has the `RunAhead` column and the `Apply` cases;
114 `P15cx.1` checks). After the rebase on `tf-base-475` (task 70, no overlapping files) the test build compiles; on cs_office `tf_bot_selftest`: 2486 passed, 0 failed, and the stages `saferun-follow` and `saferun-neutral` passed again (`evidence/after_rebase.txt`).

## Stages (`tf_test_hostage`, Default, 4 bots + the host as Special Force with god / notarget, one `tf_dev_round_restart` before each stage)

cs_office: `saferun-neutral` ok, `saferun-unsafe` ok, `saferun-cower` ok, `saferun-follow` ok, `saferun-follow rejoin` ok (`after=rejoin`, led by its Special Force bot again), `zonerun-brave fight` ok.
cs_italy: `saferun-coward` ok, `saferun-brave` ok, `zonerun-neutral` ok, `saferun-neutral` ok (here the `far` hold is shown), `saferun-follow` ok, `zonerun-coward fight` ok. (`zonerun-coward fight` first failed on a spot with one scatter
candidate: the lean statistics need two; the check now treats one candidate as not observable and the stage was re-run: ok, 4 candidates.)

What the stages show (the extracts are in `stages_results_*.txt`):
- AC2: in sight at 15 to 45 m with a route of at most 75 m: the run starts within the quiet window, log `start (from held) ... sees-zone=1 dist=`, rescued alone, nobody gets a frag (all three traits, the same 50 m).
- AC3: within 50 m behind a wall: `hold why=not-seen` for 6 s (cs_office, cs_italy).
- AC4: a zone beyond 50 m: `hold why=far` (cs_italy). No spot on cs_office sees a zone from 51 to 60 m (the zones are small), so there the stage uses a spot 51 to 70 m from a zone box where the zone is not in sight (same code path, noted in the line);
  cs_office printed `--` in its first run, before that fallback was added.
- AC5: `no-route` and `route-long` could not be shown: no map spot in sight within 50 m has a route over 75 m on cs_office or cs_italy (`--`, stated). They are pinned by `TestMayRun` (`no-route`, `route-long`, 75.01 m) and `TestSeeReach`.
- AC6: `saferun-unsafe`: a shot at it: `hold why=fight`; a Rebel bot 8 m from the zone goal in sight: `hold why=route`; the Rebel leaves: the run starts; a Rebel in sight 8 m away on the way: cover (neutral) or scatter (coward, `saferun-cower`, `zonerun-coward fight`), the run goes on after the quiet window.
- AC7: in `saferun-unsafe` a Special Force bot in sight 10 m away does not hold the run (started after 0.6 s) and the run started 22.9 s into Live; in every stage the run starts without waiting for the first 10 s of Live (stage waits removed).
- AC8: `saferun-follow`: a Special Force bot leads the hostage with a zone in sight 15 to 45 m away: after 0.3 s `start (from led-sf) ... leader=<bot>`, control `escaping`, no longer led (the HP bar goes), rescued, the leader it left got +1 frag, RESCUED +1.
  `saferun-follow rejoin`: a Rebel keeps it in cover, the run ends (45 s) and it follows its Special Force bot again (`after=rejoin`, no roll).
- AC9: the reactions on the way (H108) pass in `zonerun-*`, `saferun-unsafe`, `saferun-cower`.

## Natural rounds, before (`tf-base-473`) and after (AC1, AC11)

Default, 9 bots + the host as Special Force (god), `mp_roundtime 1.5`, 150 s per map: two full rounds and a start of a third (the clock is 90 s). A short run, so these are observations, not targets (H52).
The hold counts are the `zone-run ... hold why=` log lines, one per hostage per 10 s at most (the same count for both trees).

| map | tree | runs started | rescued alone | of them from Led by SF | hold lines by reason |
|---|---|---|---|---|---|
| cs_office | before | 0 | 0 | - | far 11, rebel-seen 3, round-start 12, sf-near 9 |
| cs_office | after | 1 | 1 | 1 | far 39, not-seen 20, fight 3, route 1 |
| cs_italy | before | 0 | 0 | - | far 21, fight 2, round-start 12, sf-near 19 |
| cs_italy | after | 0 | 0 | 0 | far 78, not-seen 2, fight 8 |

Reading: before, more than half of the holds (21 of 35, 31 of 54) were the two removed holds (`round-start`, `sf-near`); the rest are `far` (the old rule: the route was over 80 / 50 / 30 m). After, the dominant hold is `far`: in the stock maps
the hostages start more than 50 m from every zone box, so a free hostage seldom sees a zone within 50 m; the run that did start on cs_office was a hostage led by a Special Force bot that left him 5 m from the zone it saw
(`start (from led-sf) ... dist=5.1 leader=10`, `rescued alone`, the leader kept his frag). The round summary line now prints `ahead=` and `holds=` (the second round of cs_office: `zone-runs-last-round=1 alone=1 ahead=1 holds=far:69,not-seen:200,route:19,fight:24`).
Round results (cs_office, after): R1 Rebels `hostages-not-rescued`, R2 Rebels `hostages-killed` at 32.6 s; before: R1 Special Force `hostages-rescued`, R2 Rebels `hostages-not-rescued`. (Bot fights decide these; not a target.)

## Builds

x64 test build and x64 real build (`scripts\build-game.bat x64`) succeed. Real-build smoke: `scripts\smoke-map.bat cs_office 45` (kind `game`, quiet log): `logcheck: engine log OK (0 warnings)`. The full real-build smoke run of the batch is task 73.
