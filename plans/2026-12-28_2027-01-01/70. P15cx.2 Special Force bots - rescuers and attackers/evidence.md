# 70. P15cx.2 Special Force bots - rescuers and attackers - evidence (short, measured, honest; the human said "Go faster")

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, `TF_NO_MOUSE=1`, the worktree's own dist (a copy of the main dist, never `dist\x64` of the main checkout). 9 bots + the host as Special Force (god, notarget),
Default game play (`tf_mode hostage` by the map), 3 rounds per map. Files in `evidence/`: `before_*.txt` (`tf_dev_sf_escort 1`, `mp_roundtime 1.5`), `after_*.txt` (`mp_roundtime 3.0`), `ghost_cs_italy.txt`, `halls.txt`, `route_learn_run_A|B|C.txt`,
the cfgs. Round lengths differ between before (90 s) and after (180 s), so the round results are observations (H52), not a comparison; the position measure at Live + 30 s does not depend on the round length.

## Self-tests

`tf_bot_selftest`: **2486 passed, 0 failed** (2367 at tf-base-473 + 119 new: `TestRescueRoles`, `TestDealRescuers`, `TestAttackerPhase`, `TestRouteState`, `TestPickRescueRoute`, `TestLongHall`, `TestRouteSide`, `TestHostageDetour`, `TestRouteLearn`
with the file round trip, the checksum, magic, truncation, size, version, map, BSP size / hash, navigation source / hash and 256 KiB cases). No existing test was changed (the P15ct.5 pure functions stay for the old plan).

## AC10 (the one target, H148): 30 s after Live no Special Force bot other than a rescuer within 15 m of the hostage spawn

| map | plan | round 1 | round 2 | round 3 |
|---|---|---|---|---|
| cs_italy_cz | before (P15ct.5 escort, `tf_dev_sf_escort 1`) | near=4 of 5, non-rescuers near **3** | 5 of 5, **4** | 0 of 5, 0 |
| cs_italy_cz | after (P15cx.2) | 1 of 4, **0** | 0 of 5, **0** | 2 of 5, **0** |
| cs_italy | before | 3 of 5, **2** | 1 of 3, 0 | 3 of 4, **2** |
| cs_italy | after | 1 of 5, **0** | 0 of 5, **0** | 0 of 5, **0** |
| cs_italy Ghost | after | 1 of 4, **0** | 2 of 5, **0** | 2 of 5, **0** |

(`TFBOTFLANK at30 round= near= of= near-non-rescuer=`: "near" = within 15 m of the hostage start centre; the rescuers (2 of the 5 bots from 5 players) are the only ones near.) AC10 holds in all 9 rounds of the new plan. Before, the escorts and the flanker
stood around the hostages (up to 4 of 5 bots near). Note: the first `after` run of cs_italy_cz had one long-rifle attacker still 13.3 m from the spawn at 30 s (a walk that did not progress: the route's first link is a hostage drop the player links
did not reach); fixed by walking the attackers with the hostage abilities (the route's own links) and by a no-progress rule that aims further ahead after 8 / 16 s, then all rounds above passed.

## The plan (AC2 to AC6, AC8, AC9; `after_*.txt`)

- AC2 roles: `TFBOTH roles rescuers=1 attackers=3 humans-leading=0 players=4` at 4 players, `rescuers=2 attackers=3 ... players=6` at 5 or more players (the host counts), every round; `tf_test_bot_flank rescue` ok at every check.
- AC3 attackers: each active route has an attacker (`attackers on routes: 1/1/0/1/0`), `TFBOTH attack ... phase=sweep|hold-zone|hunt`, no `TFBOTH refetch` by anybody in the new plan; the zone holds last until a rescuer is near or no hostage is left (`phase=hunt`).
- AC4: `TFBOTH rescuer-replace dead=4 new=10 after=2.0` (several per run).
- AC5: `TFBOTFLANK route id= group= state=... why=rebel-heard|rebel-seen|quiet|middle|zone-end`; `TFBOTH rescuer-wait waited=` up to 20 s, then `rescuer-route ... why=waited`; with a clear or half-clear route `why=best-clear|half-clear`
  (`rescuer-route slot=10 route=3 state=half-clear why=half-clear waited=7.5`).
- AC6: `TFBOTCHAT line bot=8 kind=plan event=route-clear channel=team team=sf ... text="Clear on the left route. Go now."` (the host is a Special Force human; channel team, side sf only); rationed by the bot gap and the team window
  (`skip ... why=bot-gap|team-window`). With `tf_bot_chat off` the existing gate sends nothing (not re-run). The Ghost run produced no clear route, so no hint line there.
- AC8 / AC9 (cs_italy_cz, cs_italy, Default): `weapons=on`, one long-rifle attacker per round (`weapon_scout`, `weapon_awp`, `weapon_aug`, `weapon_dragunov`), the other attackers rifles (`galil`, `sg552`, `m4a1`, `ak47`, `famasg2`);
  `tf_test_bot_flank rescue-long`: every long-rifle attacker holds a sniper or marksman rifle (1 of 1). `TFBOTH hall slot=2 action=hold held=4.6 ... action=leave held=8.0` (hold up to 8 s, scoped, then on) and `action=leave held=1.3 other-at-far=1`
  (another attacker reached the far end first). Ghost: `weapons=off-ghost`, no sniper or marksman rifle given. A map or round without a hall on an active route: `weapons=off-no-long-hall`.

## Routes and the record (AC7, AC7b, AC7c, AC7d)

- AC7: cs_italy_cz finds **5 candidates** per group (4 x route 1, middles compared; lengths 155 / 191 / 211 / 180 / 214 m); before this task the P15cq.10 rule kept at most 3 within 2.5 x with the last 15 m distinct. **cs_italy still has 1 route**
  (`found=1 rejected=10`: every one of the 10 candidates shares 37 % to 78 % of its middle with route 1, over the 25 % limit; the map has one corridor), so its attackers all sweep that route. The planted-bomb retake keeps 2.5 x (default options).
- Long halls (H153): the design's 60 u straightness found none on either map (`halls.txt` of the first scan: the longest straight stretch was 29 to 37 m); with 150 u (3.8 m) it finds halls of 41 to 53 m on cs_italy_cz routes 2, 3, 4 and cs_italy route 0.
  `kHallStraightU` is 150 u (a deviation from the design's 60 u, reported).
- AC7b: `route-learn load map=cs_italy_cz new why=missing` -> `save records=5 why=round-end` -> `load records=5` at the next launch; run C: after `tf_dev_route_learn_corrupt` the next load is `new why=checksum` (the file is replaced at the map end).
- AC7c / AC7d (runs A, B, C): record seeded with `tf_dev_route_learn_seed` (route 3: used 8, 6 rescued; route 1: 8 used, 6 lost; route 0: 3 / 3), the file reloaded at the next launch: `route-cand idx=3 used=8.0 value=0.88 score=1.09 active=1`, `idx=1 value=0.12 active=0`,
  `idx=4 used=0.0 score=1.13 active=1` (the never-tried route gets the exploration bonus), `idx=0 value=0.48 active=0`: the best route and the untried one are used, the route that lost hostages is not. In the 3 natural rounds the untried routes were taken first
  (`route-cand ... idx=2 used=0.0 score=0.91 active=1`), a route with deaths on it dropped to value 0.35 and left the active set.

## Natural results (observations, not targets)

cs_italy_cz after: R1 Special Force `rebels-eliminated` (122 s), R2 Rebels `hostages-killed` (105 s), R3 not finished in the run. cs_italy after: R1 SF `rebels-eliminated` (160 s), R2 SF (47 s), R3 SF (51 s). Ghost cs_italy: R1 Rebels `hostages-killed` (41 s),
R2 Rebels `hostages-not-rescued`, R3 not finished. No hostage was rescued in these 3-round samples: the rescuer waits up to 20 s for a clear route (H138), the Rebel hunters (task 71 changes them) reach the hostages in 40 to 90 s on a 150 to 210 m route.
Stats line `TFBOTFLANK stats ... share=` (Special Force bot-seconds on a rescue task while a hostage needed rescue): before 98 to 99 %, after 20 to 40 % (the rest is the attackers' work, as designed).

## Builds

x64 test build clean (`scripts\build-game.bat x64 test`) on `tf-base-474`; the real build and the quiet smoke run are listed in the PR (the one real-build smoke run of the batch is in task 73).
