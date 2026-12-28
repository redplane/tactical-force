# P15cq.9: Rebel bots defend the hostages: evidence

Fork PR `redplane/PrimeXT#432` (`tf/p15cq9-rebel-defence`, merged), tag `tf-base-431`. Test build, bots only (the host is killed at every spawn, so the rounds are 5 Rebel bots against
5 Special Force bots), `tf_mode hostage`, `mp_roundtime 2`, `sys_timescale 3`, `tf_rounds_target 13`; logs in `evidence/`.

## Self-test

`tf_bot_selftest`: 2067 passed, 0 failed (new rows: guard count and radius, `LeashAllowsChase` 22.9 / 23.1 m, `HuntersFor`, `DealGuards`, `RebelProtects` and `HoldsFireFor` for every control
state, `HunterPick`, the entrance pick on two routes / one route, the hunter role name).

## Natural 5 v 5 rounds, before and after (`evidence/natural-rounds-summary.txt`)

"Before" is the same build with the test cvar `tf_dev_rebel_old 1` (70 % of the Rebel bots guard, a group no Rebel has a path to gets none, no hunters, no leash; the hold-fire rule is the new one
in both). Rebel bot deaths are the `TFBOTH death` lines (metres from the nearest hostage group).

| map, build | rounds | Rebel wins | Rebel bot deaths | farther than 23 m from every group | mean distance | hunts started / ended | leash walks | strays |
|---|---|---|---|---|---|---|---|---|
| cs_office, before | 8 | 7 | 32 | 8 (25 %) | 16.8 m | - | - | - |
| cs_office, after | 8 | 7 | 26 | 5 (19 %: 2 guards walking to their post, 2 hunters, 1 with no group) | 13.2 m | 8 / 2 | 36 | - |
| cs_italy, before | 9 | 7 | 34 | 24 (71 %) | 41.8 m | - | - | - |
| cs_italy, after | 10 | 7 | 36 | 1 (3 %) | 12.0 m | 6 / 2 | 14 | 1 trip: fetch, lead, home why=held |

- On cs_italy the old rule dealt **no guard at all** (the group centre has no node of its own, so "no path from a Rebel" removed both groups): all 5 Rebel bots hunted. Now the groups are guarded
  from the nearest reachable node (`TFBOTH guard group= has no path ...`, 10 + 5 lines).
- Hunters: `TFBOTH hunt slot= leader= start why=rescue hostages=1 dist= hunters=1/1` when a hostage was led, `pick=leader` while they saw him, `end why=rescue-over` when he died or lost it.
- Hostages killed by a Rebel bot in the after runs: 1 (cs_italy), the hostage was `led-sf` (a Special Force-led hostage limits nothing, H63; the leader is punished, H59). No Held, Going home,
  Led by a Rebel, Lost or Escaping-alone hostage was shot. Hold-fire lines (`TFBOTH holdfire` / `holdfrag`) appear in both builds.
- Entrances: 1 or 2 per group on both maps (`TFBOTH entrances group= count= sfRoutes=`); the first lines of a round show 0 when no Special Force bot was alive yet.

## Stages (`evidence/stages.txt`)

- `guard`: 5 Rebel bots, 5 guards, all within 15 m (`arrived-within-15m=5`).
- `holdfire-rebel` / `-check`: a Rebel shooting at a Special Force bot with a Held hostage in the line: no shot went through, the hostage unhurt (25 holds in the first run; on the merged build the
  stage bots often get no line on each other, then holds is 0; the check is "nothing went through").
- `holdfire-rebel-sf`: the same hostage led by Special Force: 31 / 40 shots went through (`rebel-passes`), the hostage lost health.
- `hunt-setup`, `hunt-check`, `hunt-end`: hunters 1 of the cap 1 (2 Rebel bots left), `TFBOTH hunt ... end why=rescue-over`, role back to `guard-hostages`.
- `hunt-setup last`: every other hostage killed first: `pick=hostage why=last-wins`, `shoots hostage=`, then `TFHOSTAGE end why=last-hostage-killed winner=rebel`.
- `stray-setup`: a brave hostage made Lost behind a guard: `TFBOTH stray slot= ent= fetch dist=`, `lead` (the hostage became `led-rebel`), `home`; a natural round on cs_italy showed fetch, lead and
  `home why=held`. A brave hostage may go home by itself when the calling guard's gun points at it (P15cq.5 rule): `home why=held` is logged then.
- Leash: no stage (it needs a guard outside its area and an enemy beyond 23 m); natural `TFBOTH leash slot= back dist= target=` lines (50 in the after runs).

## Real build

`scripts\build-game.bat x64` on the merged tree (`game/primext` = `tf-base-431`), `smoke-map.bat cs_office 60`: `logcheck: engine log OK (0 warnings)`; a 5 v 5 bot round on cs_italy for 5 minutes in the real
build (quiet log, `TF_EXPECT_KIND=game`): no Host_Error, Sys_Error or crash, `logcheck engine --quiet` OK.

## Gaps

- The `HunterPick` zone case (a hostage within 5 m of a rescue zone while the leader cannot be shot) is shown by the self-test only; no natural round led a hostage that far.
- Hunters are chosen by straight distance to the leader (not path length) and the entrances come from the Special Force players' positions at the first Live tick (P15cq.10 will give the routes).
- No stage for the frag hold with a Held hostage in the radius: the pure rule is in the self-test and `TFBOTH holdfrag` lines (2 and 6) show it in natural rounds.
