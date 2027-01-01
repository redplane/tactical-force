# 72. P15cx.4 Ghost bots ambush on a hostage map, a near hostage first - evidence (short, measured, honest; the human said "Go faster")

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, `TF_NO_MOUSE=1`, the worktree's own dist. 9 bots + the host as Special Force (god, notarget), Ghost game play (`+tf_mode ghost`, 4 ghost bots
against 4 Special Force bots + the host), `mp_roundtime 3.0`, 14 x 25 s of play per map. Files in `evidence/`: `natural_ghost_<map>.txt` (per-round summary made by `summ4.py` from the engine log of the FINAL binary),
`natural_ghost_firstbuild_<map>.txt` (the same on the first build of this task, before three small fixes listed under Deviations: more rounds, otherwise the same rules), `before_ghost_cs_italy_cz.txt` (`tf_dev_rebel_split 1` = the P15cv.5
ghost behaviour), `stages_cs_italy_cz.txt`, `log_lines_*.txt` (the `TF...` lines of each run), the two cfgs.

## Self-tests

`tf_bot_selftest`: **2570 passed, 0 failed** (2541 at tf-base-480 + 29 new: `TestHostageIsNear`, `TestGhostFirstTarget`, `TestNearHostageMayGo`, `TestHostageDash`, `TestGhostRouteSpotScore`). No existing test was changed.

## H157 and AC1 in the natural Ghost rounds (final binary)

- **No ghost walks to the hostage start area (AC1).** Every round: `TFBOTH split ambushers=4 ... ghosts=4 hunters=0`, four `TFBOTH ambush slot= route= kind=escort ...` lines (routes 5 / 2 / 9-10 on cs_italy_cz / cs_italy / cs_office, spots 3-5 m from the route,
  15 m or more from every hostage start), `ghost-free 0`, and **0 `TFBOTH hunt-target ... source=start` lines in every run** (before, with `tf_dev_rebel_split 1`: 6 in 3 rounds of cs_italy_cz, 109 `hunter` lines, 2 holders and 2 hunters).
  `TFGHOST at30` (the closest each ghost came to a hostage start position in the first 30 s): cs_italy_cz 54.4 to 65.8 m, cs_italy 62.8 to 76.8 m, cs_office 29.6 to 45.2 m (every round; the limit is 15 m).
- **A near hostage is struck first (AC3).** `TFGHOST hostage-stats` at each round end: cs_italy round 1 `near-events=3 went=3 swings=0 held-throw=1`, round 2 `near-events=1 went=1 swings=5`; cs_office round 2 `near-events=1 went=1`; the rounds with
  no led hostage near an ambusher show `near-events=0`. **Every near-event has its `went`** (3/3, 1/1, 1/1; the throw that held one of them for about 1 s is `held-throw`, the go followed). The log lines
  (`TFBOT ghost-hostage ... near=1 dist= watchers= sf-near= hit-recent=`) include goes with `watchers=1` and `2` (two Special Force players seeing the way: no ghost-wait), `sf-near=1` (a Special Force player within 2.5 m) and
  `hit-recent=1` (hit in the last 3 s), e.g. `slot=5 hostage=202 near=1 dist=4.5 watchers=2 sf-near=1 hit-recent=1`: the go was made under every gate H157 removes. The pace: `hostage-sneak` while nobody sees the ghost and the hostage is over 3 m,
  `hostage-run` (the dash) otherwise.
- **Struck and killed:** cs_italy round 2 the ghost killed 2 hostages (`TFHOSTAGE killed ... by=5 team=rebel`, 5 swings, Rebels won `hostages-killed` at 83.4 s). The `killed` counter of the stats line reads 0 there (deviation 3).
- **AC3b (not near = no go):** `TFBOT ghost-hostage ... refused dist=7.0 route=43.8` (7 m straight but a 43.8 m walk: across a drop or a rail), `refused dist=9.9 route=15.5` (route over 15 m), `dropped why=no-line dist=8.7 line=0.37`
  (the hostage went behind a wall: a coward hostage hides), `dropped why=far dist=12.1` (it walked away beyond 12 m). 5 `refused` and 4 `no-line` lines in the three final runs. A hostage that is not near never made a ghost leave its spot (the ambushers
  stayed at their spots; no `hunt-target`).
- **Ambush strikes (AC2):** knife hits by ghosts per run 0 to 9, from behind (x 1.5) 0 to 4; `ghost-ambush-hit` lines (the strike from a spot on a passer) 0 to 2 per run. Special Force bots walk their routes rarely in a 3 min round, so the strikes are few; the
  strike code is the existing one (P15cu.6b).
- **Alarm (AC4):** cs_office round 2: `TFBOTH alarm zone=1 by=3 leader=2 dist=28.5 answer=7 want=1` (a ghost raised it by its own sight, a ghost answered: `TFBOTH answer slot=7 zone=1`) and a second alarm for zone 0 (`answer=none`: the only other ghost was in a fight).
- **Flank (AC5):** the flashbang flank still runs: `ghost-flank` 6 / 15 / 11 lines and `ghost-flash` 9 / 31 / 16 lines on cs_italy_cz / cs_italy / cs_office.
- **Route weights (AC5b):** `TFBOTH ambush-deal route= weight= spots= preferred= bots=`: with no record every route weights 1.00 or 0.10 (a never-used route floors at 0.10) and the four ghosts are dealt one per route, heaviest first (cs_office: routes 0, 2, 3, 5 of 10). A record
  with one route used most was shown in task 70 (`route_learn` runs: the weights came from `maps/<map>.tfroutes`); the ghosts use the same deal function `DealAmbushers` as the Rebels of task 71, so the same result holds (pure function tested in task 71).

## Round results (observations, not targets, H52)

| map | binary | round | result | note |
|---|---|---|---|---|
| cs_italy_cz | final | 1 | Rebels, `hostages-not-rescued` (180 s) | no hostage near a ghost |
| cs_italy | final | 1 | Rebels, `hostages-not-rescued` (180 s) | 3 near-events, 3 went |
| cs_italy | final | 2 | Rebels, `hostages-killed` (83.4 s) | 2 hostages killed by ghost 5 |
| cs_office | final | 1 | Rebels, `hostages-not-rescued` (180 s) | |
| cs_office | final | 2 | Special Force, `hostages-rescued` (65.9 s) | alarm raised and answered |
| cs_italy_cz | first build | 1, 2 | Rebels `hostages-not-rescued`; Special Force `rebels-eliminated` | 8 near-events in round 2 (counted per hostage then), 7 went, 3 ghost knife hits from behind |
| cs_italy | first build | 1 to 4 | Rebels `hostages-killed` in all 4 (3, 2, 2, 2 hostages killed) | |
| cs_office | first build | 1 | Rebels `hostages-not-rescued` | |

The runs ended after 14 x 25 s, so each map has 1 to 2 complete rounds on the final binary (3 to 4 with the first build); a round of a quiet ghost ambush lasts the whole 180 s. Total: 12 complete rounds, Rebels 10, Special Force 2.

## Live stages (`tf_test_ghostrebel 3 2 hostage <how>`, cs_italy_cz; `stages_cs_italy_cz.txt`)

`sfnear` (a Special Force dummy 2 m from the ghost): hostage struck and killed, 34 swings, ok. `escort` (another hostage lives; before H157 the hostage was never hunted): hostage killed, 49 swings, ok. `held` (nobody leads it): the ghost went for it
(`hunts=2`, `ghost-hostage near=1 dist=8.7`, the dash at 5.7 m because the dummy sees it) and then lost the line when the coward hostage hid (`dropped why=no-line`), no damage: check FAIL (a stage geometry problem, H157 itself holds). `far` (12.5 m): the ghost first went for the
Special Force dummy (`ghost-target target=2`), walked 2.5 m and the hostage then was near (`near=1 dist=10.0`), so the stage's "never hunted" check FAILs: correct H157 behaviour, the stage cannot hold the ghost still. `last` (every other hostage dead): the hostage died right after the pick
(`dropped why=gone`) without a ghost swing (the stage's own kill of the others also hit it), check FAIL on `knife-swings=0`. So 2 of 5 hit checks and 0 of 1 "not near" check pass as written; the H157 gates are shown by the natural rounds above, not by these stages.

## Builds

x64 test build clean on `tf-base-480` + this task; x64 real build clean (`scriptsuild-game.bat x64`); real-build quiet smoke run on cs_italy_cz (`smoke-map.bat cs_italy_cz 40`): `logcheck: engine log OK (0 warnings)`. The one real-build smoke run with bots of the batch is task 73.

## Deviations from the design

1. **Spots:** the ghosts take the task-71 route spots (`SpotScore`: 3-12 m off the route, sight limit 15 m / 40 m refused) instead of a separate ghost spot band; `GhostRouteSpotScore` exists as the pure rule and is tested, and the no-mission board spots used by a ghost with no route spot
   are filtered by it (15 m from every hostage start); the H155 sight limit therefore also applies to ghosts (stricter than the design: fewer spots, never more).
2. **Flee:** a ghost in the low-health flee state is not pulled to a near hostage (the flee branch owns its movement): counted as `held-flee` (0 in every run), not the design's "flee does not cancel it".
3. **`killed` counter:** it counts only a hostage seen dead by the pick; a hostage the ghost kills while it strikes is removed first, so the counter reads 0; the authoritative count is `TFHOSTAGE killed ... by=<ghost> team=rebel` (above).
4. **Three fixes between the first build and the final binary:** the near episode counts once however many hostages of a led group come near together (the first build counted per hostage), the target stays the hostage already struck (no flip between the hostages of a group), the route
   length is the real walked length (the search cost is inflated by penalties: 19.6 for a 9 m walk).
5. A ghost also stands at its spawn until the team split is made (the camp exemption for ghosts in `tf_bot_hostage_run.cpp` is gone).
6. The `tf_dev_rebel_split 1` cvar of task 71 is the "before" switch (a Ghost match keeps the P15cv.5 holders and hunters with it); there is no `tf_dev_rebel_old` ghost mode.
