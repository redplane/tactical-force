# P15ct.6 Acceptance and documents - evidence

Test build (`TF_EXPECT_KIND=test`), own worktree `D:\big-projects\hl-p15ct6` and own `dist\x64`, `TF_LOADOUT_DIR` a scratch folder in the worktree's git-ignored `.tools` (`loadout`; the human's profiles were never read or written), `scripts\run.bat` (800x450 for the stage runs, 640x360 for the bot rounds so that three instances fit the GPU; `TF_NO_MOUSE=1`: no mouse capture, no focus steal; at most 3 instances at a time, `TF_INSTANCE` a / b / c with their own ports). Source: PrimeXT `tf-base-465` (PR 466 merged: P15ct.1-5, 7-9 and P15cu) plus this task's test-build fix. Raw extracts (text only, small) are in `evidence/`: `extract-N_*` (natural rounds), `extract-R_*` (single-player and regression runs), `extract-T_*` (repeat runs), `stages-*` (the stage suite), `stage-matrix.txt`, `natural-summary.txt`, `hits-to-kill-sp.txt`, `hits-to-kill-mp.txt`, `gap-cs_office.txt`. Bot rounds: 5 v 5 bots (easy, normal, hard, expert, expert per team) + the human host, `tf_rounds_target 13`, the default round time (5:00), `tf_weather off`, `tf_bot_chat off`; a round count is the rounds that ended before the log was cut (5, or 6 when a majority ended the match).

## 0. Verdict, honestly

- **The strict-* stages work again** (section 1). The suite on cs_office, cs_italy and cs_siege runs; every failure that is not on the human's known list is listed in section 2.2 and named in the final report: `strict-follow` / `strict-fight` / `strict-stuck` lag cells (the same family as the known AC4 cells), `lost-neutral` and `link-refused` on cs_siege, `saferun-unsafe` once, the expert standing `tf_test_botaim ray` once in four, and one real defect candidate: **`lead` on cs_italy, a hostage stood still for 120 s at a 78 u ledge** (1 run in 5; section 2.3).
- **Shown working together** in natural rounds (sections 3, 4): reversed spawns with the saved spawn file, holders and hunters, the escort, the reaction time per difficulty (expert median 0.14 s), no mode / budget hold, the CS armour counts, the drawn-pose hit boxes.
- **Not met, reported, not hidden:** (a) the follow lag of natural bot rounds is far above the AC4 limits (p95 <= 1.5 m, max <= 4 m): the median of the per-follow p95 is 2.5 to 16 m, the largest max 80 m (cs_assault); stalls of 3 s or more (a `hop` recovery) happen (9 on cs_office in 5 rounds); the stages show 1.0 to 2.3 m on the cells that pass. (b) Hostage zone runs: 2 starts in all natural rounds (cs_italy, 2 neutrals, both ended by a Rebel's Use), none rescued alone; the `hold why=` counts explain it (the route reach, a Special Force member near, round start). (c) The hit-box gap of a running **human** is 2.61 u p90 at the core (limit 2 u): the same cell task 47 reported as not met (the client clock). (d) The natural bot rescue rate is not claimed (H52).

## 1. The strict-* fix (`Place` in `server/tf_hostage_test.cpp`, test build only)

Cause (task 43's evidence had found it): tf-base-464 (P15cu.9, `e2cc86d2`) made `Place` skip a spot whose eye -> hostage-centre distance is over `kCloseRange - 2 u` whenever the stage asked for a distance **up to** `kCloseRange`. `strict-fight`, `strict-stuck` and `strict-jump` place the leader exactly 2 m (`kCloseRange`) away, whose 3D distance is always over 2 m - 2 u (the eye is 28 u above the centre), so no spot was ever clear: "no clear spot for the leader". Fix: the guard applies only when the requested floor distance is itself under `kCloseRange - 2 u` (`dist < kCloseRange - 2.0f`). The `control` stage (the P15cu.9 case: 1.7 m) keeps its guard.

| Stage | cs_office | cs_italy | cs_siege |
|---|---|---|---|
| `control` (`checks=0x1fff`) | ok | ok | - |
| `strict-fight` | ok, ok, FAIL, ok, FAIL (5 runs) | ok, ok, ok, FAIL (4) | FAIL (1: lag-now 3.47 m after the blind) |
| `strict-stuck` | ok, ok, ok, FAIL (4) | ok, ok (2) | FAIL (1: lag 5.99 m after the body) |
| `strict-jump` | ok | ok | ok |
| `strict-takeover`, `strict-handover` (8 cases) | ok | ok | ok |

No stage says "no clear spot for the leader" any more (`stage-matrix.txt`). The failures of `strict-fight` are the stage's own thresholds (fight p95 <= 1.5 m in 0.25 m cells: 1.75 m in the failing runs; or lag-now after the blind <= 1 m); `strict-stuck` fails on "in its place 12 s later: lag now 1.20 m". They pass in other runs of the same code: lag cells, as in task 45's own evidence (`strict-stuck` FAIL / ok there too).

## 2. The hostage stage suite against the known-failure list

### 2.1 Self-tests (client, test build; every run prints them)

`tf_hostage_selftest` 645 / 0, `tf_bot_selftest` 2371 / 0, `tf_mode_selftest` 338 / 0, `tf_armour_selftest` 60 / 0, `tf_hitbox_selftest` 68 / 0, `tf_nav_selftest` 350 / 0, `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority` inside), and all 61 self-test suites of the client (`extract-P_hp_stages.txt`; the `ghost` 157, `loadout` 448, `killcam` 347 ... all 0 failed). Waypoints win: `TFNAV source=waypoints` on every map (`nav-source` stage ok on cs_office, cs_italy, cs_siege).

### 2.2 Stage matrix (`stage-matrix.txt`; ok / FAIL counts over all runs, 2 to 5 runs per cell)

On the known list (the same names failed in task 43, 45 and 46 evidence): `lost-coward` (cs_italy, cs_siege), `lost-brave` (cs_office, cs_siege), `blocked` (cs_italy), `blocked-hostage` (cs_italy, cs_office), `link-jump` (cs_office), `gunfight-coward` (cs_italy, cs_siege), `gunfight-neutral`, `leader-duck` (cs_siege), `call-coward` crosshair=0 (cs_office), `strict-follow` lag cells (cs_office 1 ok of 4, cs_italy 0 of 4: p95 1.75 to 16 m, max 2.64 to 20.8 m; every cell at 3 followers or more fails the limits, one ok at walk 4 on cs_office), the escort stages `rescue-first` parts 1-3 (no leader walking in 90 s; part 4, no hunting, ok: 464 samples, 0 bad), the missing `tf_breaktest` map (the `me_*` melee regress runs were not repeated: the map is not installed).

Everything else passed: `call-brave`, `call-neutral`, `stop`, `lock`, `rebel-use`, `takeover`, `leader-dead`, `doorway`, `cull`, `real-shot`, `nav-source`, `link-crouch`, `link-drop`, `lead`, `lead-round`, `control`, `strict-takeover`, `strict-handover`, `strict-jump`, `saferun-brave|neutral|coward`, `saferun-cower`, `zonerun-<trait>` (+ `fight`), `spawns`, `spawns-cam`, `spawngen` (cs_office, cs_italy, cs_siege, cs_assault: ok 4 / 4; every spawngen: missing -> generated, reload does not regenerate, stale map regenerates, hand file kept), `escort`, `escort-roles`, `push`, `holdzone`-family: `guard`, `hunt-ambush` (hunters at their ambush in 34 to 73 s), `leash-near`, `hunt-setup`, `hunt-check`, `hunt-end`, `leader-dead`.

**Not on the list (named here and in the final report):**

| Failure | Where | What |
|---|---|---|
| `lost-neutral` | cs_siege (ok on cs_office, cs_italy) | `checks=0x57`, "Held at its spot (1.1 m from it)": the same family as `lost-coward` / `lost-brave`; task 45 listed `lost-neutral` on cs_italy |
| `link-refused` | cs_siege | `no clear spot for the leader at node 118` (the link stage's own placement; task 45 listed "no clear spot on cs_siege") |
| `strict-fight` / `strict-stuck` | see section 1 | lag thresholds |
| `saferun-unsafe` neutral | cs_office once (ok on cs_italy) | `flags=0x3f` all set, FAIL on the last item "rescued alone 0": the run went on but the hostage was not rescued before the stage ended |
| `holdfire-check` / `holdfire` / `holdfire-rebel-check`, `leash-check far` | `tf_test_bot_hostage` (cs_office / cs_italy) | `holdfire-check`: on cs_italy the hostage was killed (`holds=19 hostage-alive=0 aim-point=-1`), `holdfire` "no hostage with 200 u of open floor on both sides", `holdfire-rebel-check` "no held shot", `leash-check far` on cs_office `walk-back frames=0`: task 42's own evidence had the same stages flaky |
| `lead` | cs_italy, **1 run of 5** | **the hostage stood still from 35 s to 150 s** at (-381 -1076 -152), 25.5 m from its leader (the leader at the zone): `TFHOSTAGE stuck ... mode=graph step=slide / graph-ahead / hop for=3.0s excess=27.3m ahead=[free]` and then nothing; `rescued=0 after 150 s`. The other 4 runs on the same map rescued in 34 to 38 s (`T_evLead_cs_italy_a|b|c`: ok); the spot is the top of a 78 u drop (`trail-leap down from (-383 -1162 -152) to (-499 -1162 -230)`). |
| `tf_test_botaim ray` expert standing | R_ba_d3 once in 4 | share 18.4 % against 64-68 (the crouched cell and the other 3 runs ok: 63.5-68.3); `ba_d0` (easy) ok |
| `tf_test_hitbox face` / `bring` / `god` | de_dust2 | `no clear spot` / `needs two living players` (the host is not alive 0.2 s after the client joined in team rounds; with `tf_mode classic` it is not alive in time either); `setup`, `memo`, `scope`, `far` ok, `context` ok in the classic run (states 24 / 24), FAIL in the other when `face` had not placed the shooter (states 0 / 0) |

### 2.3 The `lead` stall (the one candidate defect)

`S_evLead_cs_italy` (and `extract-S_evLead_cs_italy.txt`): `hostage at (-381 -1076 -152) state=following move=run, leader ... 25.5 m apart` from 35 s to 150 s, three `TFHOSTAGE stuck` lines (slide 1.1 s, graph-ahead 2.0 s, hop 3.0 s, excess 27 m), no further recovery. The strict follow's rule is "never stuck ... no teleport"; here the last resort (the hop) did not get it over the ledge. Not changed (a rule or an AC4 limit of task 45; reported to the human). Natural rounds show the same family: `TFHOSTAGE stuck ... step=hop` (a stall of 3 s or more) 9 times in the 5 rounds of cs_office at three spots (e.g. (471 -550 -160)).

## 3. Natural 5 v 5 rounds (Default and Ghost, four maps; `natural-summary.txt`)

| Map, game play | Rounds | Winners (rebel / sf) | Rebel spawn source | Split (rounds / holders / hunters) | holdzone / ambush / hunt-start lines | Escort plans / escort lines / refetch / hand-overs | Hostages rescued by SF | SF bot-seconds on a rescue role |
|---|---|---|---|---|---|---|---|---|
| cs_office Default | 5 | 2 / 3 | zone-file (11) | 7 / 21 / 14 | 75 / 15 / 14 | 7 / 79 / 17 / 4 | 13 | 99.1 % |
| cs_italy Default | 5 (6 incl. a draw) | 0 / 5 | zone-file (10) | 6 / 18 / 12 | 83 / 15 / 11 | 6 / 104 / 27 / 11 | 7 | 99.2 % |
| cs_assault Default | 5 | 4 / 1 | zone-file (12) | 7 / 21 / 14 | 127 / 14 / 11 | 7 / 340 / 30 / 2 | 4 | 99.6 % |
| cs_siege Default | 5 | 2 / 3 | zone-file (11) | 7 / 21 / 14 | 69 / 14 / 21 | 7 / 250 / 38 / 7 | 4 | 98.7 % |
| cs_office Ghost | 5 | 1 / 4 | zone-file (11) | **none** (ghost bots) | 0 | 7 / 200 / 6 / 1 | 18 | 97.9 % |
| cs_italy Ghost | 5 | 4 / 1 | zone-file (10) | none | 0 | 7 / 502 / 16 / 2 | 10 | 99.2 % |
| cs_assault Ghost | 5 | 3 / 2 | zone-file (12) | none | 0 | 7 / 465 / 32 / 0 | 7 | 99.6 % |
| cs_siege Ghost | 5 | 5 / 0 | zone-file (11) | none | 0 | 3 / 333 / 3 / 0 | 2 | 94.1 % |

- **Reversed spawns.** Every round log has `TFHOSTAGE spawns swap=1 sf=info_player_deathmatch rebel=zone-file points=10..12 nav-source=waypoints`; the Rebel spawns (`TFHOSTAGE spawn ... source=zone-file`) and the Special Force spawns (`rebel-spawn` = `info_player_deathmatch`) alternate as designed; `tf_test_hostage spawns` (4 restarted rounds on each of cs_office, cs_italy, cs_assault, cs_siege): `rebels=5 near=5 sf=4 atDm=4 apart=1`, 5 to 12 distinct start points; first load generated and saved the file (`spawngen`: cs_office 6 + 6 CSDM = 12 points in 1.6 ms, cs_italy 2 + 10 in 0.6 ms, cs_assault 5 + 7 in 5.2 ms, cs_siege 6 + 6 in 2.5 ms; `rebel=zone-gen`), every later load `rebel=zone-file`, `nav-source=waypoints`. Ghost: the same swap (`TFGHOST match=on mode=hostage-rescue`).
- **Holders and hunters.** The split lines are per round (Default only; Ghost bots get none, as designed): holders 3 and hunters 2 of 5 Rebels (`ZoneHolderCount`); holders post at 2 to 13 m of the zone; hunters reach their ambush point 34 to 73 s after Live in the isolated stage (`hunt-ambush`); in natural rounds the `ambush-arrived` line is rare (0 here: hunters are drawn into fights before they arrive).
- **The Special Force escort.** One plan per round (`TFBOTFLANK plan ... objective=zone`), the leader / escort / flanker split, the share of Special Force bot-seconds on a rescue role while a hostage needs rescue: 94 to 99.6 % (expected about 100 %; the rest is the first decisions after a respawn); leaders shoot while walking (`lead-fight` 83 to 267 lines per run); re-fetch after a lost hostage 6 to 38 times per run (`TFBOTH refetch`).
- **Hostage control.** No `call ... result=taken` follow change in any round; hand-overs (H104) 0 to 11 per run (counted: `handovers-last-round=` and `TFHOSTAGE handover`).
- **Follow lag (AC of task 45), NOT met in natural rounds.** `TFHOSTAGE follow-stats` per follow, the p95 of the lag in metres: median 2.5 (cs_siege) / 3.25 (cs_office) / 6.25 (cs_italy) / 16 (cs_assault) in Default, 3.6 / 5.8 / 15.8 / 6.2 in Ghost; the worst follow max 12 to 80 m. The 16.00 is a ceiling value of the statistic. A leader that is a bot runs through fights and doors; the stages that drive a calm leader show 1.0 to 2.3 m p95. Stalls: the cumulative `stand-behind` of a follow is 4 to 6 s in the worse cases (a longest single stand is only measured by the stages: 0.0 to 1.5 s); `step=hop` (3 s of no progress) 9 times on cs_office. The rule "no stall longer than 3 s" is therefore not shown for bot leaders; reported.
- **Zone runs (task 46).** Starts: cs_italy Default 2 (two neutral hostages, route 34 m, `safe-for=5.6`, both ended `why=control-going-home` by a Rebel's Use), 0 on every other map. Hold reasons (all rounds of a run) explain the rest: cs_office far 55 / sf-near 13 / round-start 28; cs_siege route 29 / sf-near 37 / rebel-seen 9 / fight 7 / far 19; cs_assault far 118 / no-route 58; Ghost cs_italy sf-near 58 / fight 25. No run started while Rebels held the zone or watched the way, in the first 10 s of Live (`round-start` holds 24 to 28 per run), or with a Special Force member in sight within 20 m (`sf-near`). Stages: `saferun-brave|neutral|coward` ok on cs_office and cs_italy, `saferun-cower` ok, `saferun-unsafe` ok on cs_italy, FAIL on cs_office once (section 2.2), `zonerun-<trait>` and `zonerun-<trait> fight` ok on both maps.
- **Bot fire (task 39), expert about 0.4 s or less: met.** `TFBOTREACT` first sight to first shot, pooled over the four Default maps / the four Ghost maps / Team Deathmatch: easy median 0.51 / 0.50 / 0.52 s, normal 0.37 / 0.37 / 0.37, hard 0.23 / 0.23 / 0.23, **expert 0.14 / 0.14 / 0.13 s** (p90 0.26 / 0.24 / 1.41; the TDM p90 holds the AWP zoom). `why-held`: Default 2327 `none`, zoom 56, release 43, nogun 34, teammate 32, hostage 28, tap 9, other 6; **0 `mode`, 0 `budget`**; `burst` 5 holds in Ghost (all moving experts, delay 0.37 s at the longest) and 0 in Default. `TFBOT trace-budget used=579..1149 denied=3..14 bots=10` (a few lines per run, the budget is 2000 per second).
- **Hostage hunt of the Special Force / Rebel fire at hostages:** `TFBOTH holdfire` lines present; the kills of hostages by bots are counted in the round logs (`TFROUND end why=hostages-dead` none in the natural rounds).

## 4. Armour, hit boxes, single-player

- **Hits to kill an armoured target, per gun (the CS counts), real hits through `TraceAttack` / `TakeDamage`:** `tf_test_armour_hit 1 all` and `hitstokill-all` in single-player (victim the host, `R_arm_sp`: 26 gun rows) and multiplayer (victim a bot, `R_arm_mp`: 26 rows, **26 of 26 pass in each**): `hits-to-kill-sp.txt`, `hits-to-kill-mp.txt` (class, twin, ratio, share, damage, hits, model, before(1.0)). Examples: AK-47 4 (before 6), M4A1 5 (7), Galil 5 (8), FAMAS 6 (8), P90 9 (13), USP 10, Glock 13, P228 8 (10), Deagle 4 (6), MAC-10 12 (10: the one gun that gets worse), AWP 1 (2) in MP; the TF-only twins AR-10 3 (SG550, 1.45), Dragunov 2 (G3SG1), MP7 8 (P90), Serbu 17 (M3), Colt Python 4 (Deagle), Beretta M9 8 (Elites). The other 28 armour stages (head with / without helmet, explosion 2 %, concussion none, melee 10 %, fall, drowning ...) pass in SP and MP.
- **In the natural rounds** (all weapons mixed, armoured victims): 2.3 to 4.1 armoured bullet hits per gun kill (Default 3.9 / 2.9 / 4.1 / 3.7 on office / italy / assault / siege, Ghost 3.1 / 1.7 / 2.4 / 2.5, TDM 2.3 incl. headshots); the staged table above is the per-gun number.
- **Hit boxes (task 47):** `tf_hitbox_selftest` 68 / 0; stages `setup`, `memo`, `scope`, `far` ok; `context` ok (states 24 / 24, newest 20 ms vs 300 ms back) in the classic run, FAIL in the runs where `face` could not place the shooter (section 2.2: a stage-setup problem). The single-player run `R_hbsp` (host + NPC): `setup`, `memo` ok. **Gap run** (host + a second client as the shooter on cs_office, `evidence/gap-cs_office.txt`, 2043 paired commands, stair samples 0): p90 core / limb: bot standing 0.10 / 0.10, bot crouched 0.10 / 0.14, bot crouch-walking 0.51 / 0.56, bot running 1.76 / 1.90 (**pass**), human standing 0.10 / 0.10, human crouched 0.10 / 0.10, human crouch-walking 0.76 / 0.85, **human running core 2.61 (FAIL, limit 2; limb 2.97 pass)**. Clock error mean 6.5 ms, median 6.3, p90 15.2. This is the cell task 47 reported as not met (running 147 u/s, +-10 ms of the shooter's client clock); the cs_italy run is not repeated.
- **Regression of the aim, shield, melee, armour, pitch stages (task 47's list):** `tf_test_shield` SP 26 ok / MP 25 ok, 0 FAIL; `tf_test_botshield` 50 ok, 0 FAIL; `tf_test_botaim ray` / `ghost`: all ok except the one flake (section 2.2); the melee regress needs `tf_breaktest`, not installed (the known gap).
- **Single-player unaffected where the design says:** single-player armour hits (above), the NPC shot at the drawn boxes (`R_hbsp`), the hostage round removed (`TFHOSTAGE` lines only in multiplayer), no bot lines in SP runs.

## 5. One non-hostage game play with bots (A6)

Team Deathmatch on de_dust2_cz (`N_tdm_de_dust2_cz`, 10 bots + host, 10 minutes): no `TFHOSTAGE`, no round / spawn swap (`TFTDM`, the TDM spawn files), `TFBOTREACT`: expert median 0.13 s, `why-held` `none` 221 / zoom 40 / nogun 18 / teammate 11 / other 11 / release 4 / tap 2, **0 mode / burst / budget**; `trace-budget` lines 3 (denied 3 to 6 of ~700); armour hits per gun kill 2.3.

## 6. Builds and the real build

- **Clean x64 test build** (`scripts\build-game.bat x64 test`, 1263 steps, `GAME x64 OK`, `BUILD_KIND.txt` test) and **clean x64 real build** (`scripts\build-game.bat x64`, 1263 steps, `GAME x64 OK`, kind `game`: no self-test, `tf_test_*` or `tf_dev_*` command, `test maps: 0 moved out of the real game`). No file under `engine/` changed.
- **Real-build smoke:** `scripts\smoke-map.bat cs_office 60` and `scripts\smoke-map.bat de_dust2_cz 60` with `TF_LOADOUT_DIR` set: `smoke-map: build kind=game`, `logcheck: engine log OK (0 warnings)`, exit code 0 (the quiet `engine.log` holds no `Host_Error`, `Sys_Error` or crash line).
- **Real-build listen server + a second client:** a 8-slot host with 8 bots on cs_office (`+tf_bot_quota 8`) and a second client connecting to it ran for more than 3 minutes: both processes stayed up, both quiet `engine.log`s hold only the 4-line header (0 `Host_Error`, `Sys_Error`, `Fatal`, crash lines).
- A real-build single-player run is the smoke run above (single-player map start, no bots, no NPC message).

## 7. Tests changed across P15ct (from `git log` of `tf-base-446..tf-base-465`, each approved by the human with the task's answers)

| Task | Test | Change |
|---|---|---|
| 39 (P15ct.1) | `tf_test_bottactics ... check mode` (`tf_bot_tactics_test.cpp`) | rewritten for "no hold for a mode switch"; `TestWantedMode`, `TestBotCombat` unchanged |
| 40 (P15ct.2) | `TestArmourPenetration` -> `TestArmourPenetrationTable`; stage `penetration` and line `penetration-hook` (`tf_armour_test.cpp`) | per-weapon CS ratios (Q12) |
| 41 (P15ct.3) | none (additive: `TestHostageSpawn*`, `TestSpawnClassFor`, stages `spawns`, `spawngen`) | - |
| 42 (P15ct.4, 4b) | `tf_test_bot_hostage` `guard`, `leash-far`, `leash-near`, `leash-check`, `hunt-setup`, `hunt-check`, `stray-setup`, `stray-check` (the holders and hunters) | rewritten; `holdfire*` unchanged |
| 43 (P15ct.5) | `tf_test_bot_flank` `check`, `push`, `cam`, `arm-shots` in a hostage round | escort plan; bomb retake unchanged |
| 45 (P15ct.7) | stages `takeover` (expects `taken`), `gunfight-neutral` (a Rebel bot leads it) | H97 / H98 |
| 46 (P15ct.8) | `TestSeesZone` removed (-> `TestRunReach`, `TestSafe`, `TestMayRun`, `TestRunReaction`); stages `zonerun-<trait> [fight]` (out-of-range step, spots, waits) | H105 |
| 47 (P15ct.9) | the `ModelAccuracy` bot aim calibration table re-measured (`tf_test_botaim ray` passes again); the hit-box stages are new | H114 |
| 44 (this task) | stage helper `Place` (test build) | only a floor distance under 2 m - 2 u keeps the eye-distance guard |

## 8. Documents

`CLAUDE.md` and the three agent wiring blocks (identical lines): the Hostage rescue bullet (reversed spawns, strict follow, zone run, holders and hunters, the REPLACED marks), the Damage kinds and armour bullet (per-weapon CS ratios), the new "New gun -> add its armour-penetration row" bullet, the new "Bots fire at once" bullet, the existing escort and hit-box text kept; `TACTICAL_FORCE.md` (the REPLACED marks on P15cq.9 / P15cq.10, a section "P15ct in one place"); `hostage-rescue-p15ct/proposal.md` section 10 (H81-H114); `features.md` (the P15ct and P15cu sections marked done). Not changed: `tf_version.h`, `MEMORY.md`, the engine.
