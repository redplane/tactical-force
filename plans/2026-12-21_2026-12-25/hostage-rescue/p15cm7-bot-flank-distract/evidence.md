# P15cm.7 evidence (2026-12-27)

Own worktree, fork and engine cloned inside it, own `dist\x64` (`.tools\before` holds a copy of `tf-base-400` + H45 for the "before" runs), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`. Natural play: a listen server, 10 bots (5 v 5), no staging, the host a Rebel killed every 12 s (`evidence/st_rounds.cfg`, as P15cm.6 / 6b), **the product default clock** (H45: 5:00 for a hostage round, 2:30 for bomb defuse; `mp_roundtime` not set). Run script `evidence/run_rounds.sh`, tables `evidence/tables.py` (hostage) and `evidence/bomb_table.py` (bomb), outputs `evidence/tables-*.md`, log extracts `evidence/extracts/`. **Before** = `tf-base-400` + H45 (the 5:00 default) with the flank planner absent; **after** = this task. A listen server match ends after 5 round wins and the vote then picks any next map, so a run counts the rounds of its own mode (hostage / bomb) only, whatever map they were played on; rounds that started with fewer than 10 players (the warm-up round) are not counted.

## 1. Hostage rescue, default clock 5:00 (the final build, 14 to 16 counted rounds per setting, two runs each)

| Map | Build | Counted rounds | **Rescue wins** | SF win by eliminating the Rebels | Rebel win by eliminating SF | Rebel win by the clock (hostages not rescued) | Average round | Hostages rescued by bots | Plans |
|---|---|---|---|---|---|---|---|---|---|
| cs_office | before | 15 | **0** | 4 | 7 | 4 | 185 s | 10 | none |
| cs_office | **after** | 16 | **0** | 6 | 3 | 7 | 191 s | 4 | flank x19, pushes: flanker-down 9, timeout 7, arrived 1, enemy-at-objective 1 |
| cs_italy | before | 16 | **0** | 8 | 8 | 0 | 97 s | 0 | none |
| cs_italy | **after** | 14 | **0** | 6 | 8 | 0 | 134 s | 0 | waves x16, flank x1 |

(`evidence/tables-final.md`; the single-run history of the three intermediate builds is `evidence/tables-history.md`.)

**Result, honestly: 0 rescue wins in every setting, before and after.** The planner works (every round with two or more Special Force bots got a plan; `cs_office` has a second route in 19 of 19 plans, `cs_italy` in 1 of 17: its hostage rooms have one door, so the team goes in two waves), but it did **not** produce a rescue win, and the numbers are too small to show a change in either direction: on `cs_office` the Rebels' elimination wins fell from 7 to 3 of 15 / 16 and the Special Force's rose from 4 to 6, but the rounds the clock ends rose from 4 to 7 and the hostages rescued by bots fell from 10 to 4; on `cs_italy` nothing moved. A rescue win needs every living hostage out, and a round also ends the moment a team is eliminated, so the elimination fights decide most rounds before (or instead of) a rescue.

What the logs show:
- **Flank on `cs_office`:** every plan was a flank (`TFBOTFLANK plan objective=hostages kind=flank bots=5 flankers=2 main=4924 second=5301 distinct=1`, 2 flankers and 3 distractors). The flankers walk the second route in 12 m hops (`TFBOTFLANK walk`); the push came because a flanker was down (9 times), the hold timed out (7), a flanker arrived (1) or fought at the objective (1). The flankers rarely arrive within 10 m of the objective (the second route is 5000 u long): the push mostly comes from the fighting.
- **Waves on `cs_italy`:** the second search finds no route whose last 15 m differ (`distinct=0`, second route 1.2 to 1.5 x longer): 16 waves plans of 17.
- **Cover and the run-past:** 27 `TFBOTH cover` lines on `cs_office`, 199 on `cs_italy` (a bot with nothing to rescue walks with a leader). The first build's cover walk was cleared every tick (found in the logs as a flapping `TFBOTH task` line, 976 task lines in one run against 63 to 220 after the fix) and is fixed in the shipped build.
- **Time-outs:** more `cs_office` rounds ran out of clock after the change (7 of 16 against 4 of 15): with a bigger sample this may be the cost of the 20 s hold and the 12 m hops; it is the number to watch.
- Three intermediate builds were measured and fixed on the way: the hop clock counted the time a bot spent fighting (flankers skipped their hops), the cover walk was cleared every tick, and the first `cs_office` after-run was made before both fixes (`tables-history.md`).

The 150 s and 3 min columns were **not** run (H45 makes 5:00 the product default; the human said a 150 s column is optional).

## 2. Bomb defuse (retaking a planted site), default clock

`de_aztec`, `de_cbble`, `de_dust2`, `de_inferno`, one run each per build (two for `de_dust2` / `de_inferno`), all with the waypoint file (`TFNAV source=waypoints`):

| Build | Runs | Counted rounds | Rounds with a planted bomb | Defused | Exploded | Other end of a planted round | Rounds with no plant: SF eliminated the Rebels | Rebels eliminated SF | Clock |
|---|---|---|---|---|---|---|---|---|---|
| before | 6 | 41 | 10 | **5** | 3 | 2 | 17 | 8 | 6 |
| **after** | 6 | 48 | 15 | **5** | 4 | 6 | 21 | 8 | 4 |

(`evidence/tables-bomb.md`; plans: flank x9, waves x4; pushes: timeout 8, enemy-at-objective 2, arrived 1, flanker-down 1; skips: `bomb-time` 1, `one-bot` 3, `no-start-node` 1.) **The defuse share of the planted rounds is 5 of 10 before and 5 of 15 after**: no improvement, and with 10 and 15 planted rounds no statement either way. The reason visible in the logs: the planted bomb has 45 s, a second route is 2000 to 3800 u (14 to 26 s of running), and the bomb-clock rule (`FlankFitsBomb` margin of the design: 5 s more than `DefuseFeasible`) pushes everybody in after 14 to 22 s (`push why=timeout age=14.0 alive=1 nearest=1626`) before the flanker has arrived: the flank has no time to work under a 45 s bomb, so it is mostly a split of the team. The defuser rules of P15o are untouched and take over at the push.

## 3. Self-tests and stages (test build)

`tf_bot_selftest` 1930 / 0 (the new `TestFlank*`, `TestDecideSplit`, `TestAssignRoles`, `TestShouldPush`, `TestIsFlank`: +48), `tf_killmark_selftest` 84, `tf_hostage_selftest` 250, `tf_nav_selftest` 338, `tf_navmesh_selftest` 233 (with `TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 341 (+2, H45), `tf_create_server_selftest` 144 (+9, H45): all 0 failed (`extracts/selftests.txt`).
Live stages (`extracts/stage-plan-push-forget.txt`, `stage-mesh.txt`): `status` / `check` (the plan and the split are the rule's), `push timeout` / `push arrived` (forced push lines), `forget` (a new plan the next tick), and **the same plan made on the navigation mesh** (`tf_dev_navmesh_ignore_pwf 1`: `TFNAV source=mesh-generate map=cs_italy pwf=ignored`, then `TFBOTFLANK plan objective=hostages kind=waves ...` and `check ... ok`); the waypoints-win line (`TFNAV source=waypoints`) is in every natural run. The `bomb` stage of the design is covered by the natural runs (plans, the `bomb-time` skip) and `TestFlankFitsBomb`.

## 4. Screenshots (looked at)

- `shots/flank-walker-second-route-office.png`: `cs_office`, natural play, `tf_dev_bot_flank_draw 1`: a flanker (centre) walking the **second route** (orange / yellow beam) through a storage room, HUD clock 04:19 (the 5:00 default).
- `shots/flank-walker-main-route-drawn-office.png`: another flank round: a flanker on the part of its way that it shares with the main route (blue beam), clock 03:35.
- Not captured in a usable frame this time: a distractor holding (an earlier run's shot showed three bots holding at a corner, `kind=distract-hold`; the file was lost when the screenshot folder was cleared) and a natural rescue (none occurred). The top-down overview shots were looked at and are not usable (roof and fog).

## 5. Real build

`scripts\build-game.bat x64` (kind game) and a smoke run: see the PR (`evidence/extracts/smoke-real.txt`).

## Failed / skipped

- 0 rescue wins; the bomb retake is not better (above).
- **Three runs hung and were killed** (not the change: one of them is a `before` run): `before` `de_dust2` (after round 7, at the end of the match, the next map), `before` `de_inferno` second run `bb4`, `after` `de_inferno` and `a11` (a stall in the minimap rendering of a listen server); their logs up to the stall are used. Every table counts only completed rounds.
- 150 s and 3 min columns not run (see above).
- The `distract-hold` screenshot is missing, see 4.
