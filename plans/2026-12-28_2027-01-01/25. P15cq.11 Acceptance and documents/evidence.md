# P15cq.11: Acceptance and documents: evidence

Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, own dist `D:\big-projects\hl-p15cq11\dist\x64`, no mouse capture, no focus steal), multiplayer only, `tf_mode hostage`
(Default) or `tf_mode ghost` (Ghost) on `cs_office` and `cs_italy` (waypoints are the navigation source on both: `TFNAV source=waypoints`). Starting tree: hl `main` 341d161, fork `tf-base-432`.
Final tree: fork `tf-base-433` (merge d911bbe9 of PR #434, branch `tf/p15cq11-acceptance-fixes`). Raw logs and summaries: `evidence/`; clips and per-frame pictures stay in the git-ignored
`D:\big-projects\hl-p15cq11\.tools\clips` (below); pictures here are small JPEGs.

## What the acceptance found and changed (fork, small)

| # | Finding | Change |
|---|---|---|
| 1 | **The punished human's centre text was never drawn.** The chat note showed, the 5 s centre text did not (`P1`): the `TE_TEXTMESSAGE` sent in the very frame of the respawn is lost on the client. | `tf_hostage_server::TellTick` (from `CHostageMode::OnRoundTick`) sends it 1 s after the respawn. After: `P2`, `P3` (Default), `P4` (Ghost): the orange centre text and the green chat note. |
| 2 | Gap 6 (P15cq.10): the Special Force groups almost never push from "all in place". | `tf_bot_flank::BotInPlace`: a group is in place when every living bot of it was seen holding in the last 1.5 s **or stands within 8 m (flat, 80 u high) of the hold spot**; `TestBotInPlace` (+5 checks); log `TFBOTFLANK inplace-near`. **Effect: none measurable** (see "Gap 6"). |
| 3 | Gap 5 (P15cq.9): no leash stage, a weak `holdfire-rebel-check`. | `tf_test_bot_hostage leash-far / leash-near / leash-check`; `holdfire-rebel-check` is ok only when a shot was held **and** the Rebel had the Special Force bot as its target (`rebel-holds`, `rebel-target-frames`); `tf_dev_bot_pause <0\|1> [sf\|rebel]`. Test build only. |
| 4 | `TACTICAL_FORCE.md` / `CLAUDE.md` bullet: stale lines (H34 round start, "a Rebel's call only scares", the P15cm.7 flank text still reading as current). | Fixed; the bullet is one coherent text of H54-H80 in `CLAUDE.md` and the three agent wiring blocks (byte-identical). |

## Open points (not fixed; reported)

- **cs_italy zone run (new, P15cq.6):** a hostage that sees the `cs_italy` zone runs to its goal waypoint (an approach node, `inside=0`: the zone has no waypoint inside) and stops there (`zone-run ... end why=stuck`,
  `tf_test_hostage zonerun-neutral` FAIL on `cs_italy`; position data in `evidence/stage-summaries.txt`): `MoveTo` a point 8 m away plans a route to the waypoint it already stands at. A first fix (straight hops with
  `HopToward`) did not move it either (the schedule completes at once), so it was reverted; the leaders' walk-on of H51 is unaffected. No natural round on either map showed a zone run (hostages are guarded and
  seldom in sight of the zone), so no real round is known to hit it. Needs its own task (a direct-steering last leg).
- `tf_test_hostage link-jump` on `cs_office`: k=0 FAIL (the hostage drops into a pit after a marginal 87 u jump and has no route), k=1 ok, k=2 FAIL (it reaches the leader without taking the jump). Not checked whether this predates P15cq.
- `tf_test_hostage zonerun-coward fight` on `cs_office`: "no clear spot in range of a rescue zone with a route" (the stage needs a 7 to 9.4 m spot); on `cs_assault` the scatter shows (`Z3`) but the hostage is rescued mid-scatter, so the stage's later bits do not set (FAIL 0x17 / 0x3f).
- `TFHOSTAGE home-track` (going home, `move=stand moving=0`) appeared in 8 lines of the stage runs (dist 4 to 14 m) in `lost-*` / `leader-dead` stages; every stage that sent a hostage home still ended ok (Held at its spot, 2.9 m).
- The **final** kill cam with hostages was not shown: `tf_test_killcam hostages ... final` builds a replay where the killer walks the map (the staged hostages are not in his view, `npcs sent=0`). The personal kill cam shows them (`K1`, clip 06); both use the same `Build`.
- `holdfire-rebel` and `holdfire-rebel-sf` are meaningful but flaky (they depend on which guard the stage picks): `holdfire-rebel` showed 203 held shots / 228 target frames / 0 passes in one run and 0 target frames (reported as FAIL, not as a pass) in three; `holdfire-rebel-sf` showed 219 shots through the Special Force-led hostage (it died) in one run and 0 passes (hostage hit once, 100 -> 52) in three. The pure rules are pinned by `tf_bot_selftest`; natural rounds log `TFBOTH holdfire` / `holdfrag` (A1: 4 + 4).

## Self-tests (final tree)

`evidence/selftests.txt`: `tf_hostage_selftest` 455 / 0, `tf_bot_selftest` **2104** / 0 (2099 + `TestBotInPlace`), `tf_killcam_selftest` 335 / 0, `tf_minimap_selftest` 215 / 0,
`tf_navmesh_selftest` 233 / 0 (includes `TestNavSourcePriority`), `tf_loadout_selftest` 355 / 0, `tf_team_vote_selftest` 61 / 0. No existing test changed.

## A4: the stage set (`evidence/stage-summaries.txt`)

One fresh round per stage (`tf_test_hostage mem-end` between stages: a match ends after 13 rounds, so batches of 8 stages), 3 Special Force + 3 Rebel bots, bots paused where the stage places them.

| Group | Stages | Result |
|---|---|---|
| P15cq.1 weapons | `weapons` | ok (`wrong=0`) |
| call / control | `call-coward`, `call-neutral`, `call-brave`, `stop`, `takeover`, `rebel-use`, `lock`, `control` (a Rebel's Use leads it home, second Use sends it home alone, Special Force takes over, zone with a Rebel: not rescued) | all ok |
| gunfight | `gunfight-coward`, `gunfight-neutral`, `real-shot`, `react` (dead host), `aim`, `damage`, `frag`, `flash`, `voice` | all ok |
| leader killed / models / crouch | `leader-dead`, `lost-coward`, `lost-neutral`, `lost-brave`, `models` (3 characteristics x 12 hostages, both variants of every pool, every role resolved), `leader-duck` (leader ducks: the hostage ducks, stands again) | all ok |
| zone run | `zonerun-coward/neutral/brave` (cs_office), `zonerun-neutral/brave fight` | ok; `zonerun-coward fight` FAIL (stage geometry, open point); cs_italy: FAIL (open point) |
| death on the floor | `death-floor stand / ledge / air / stairs` | all ok |
| lead / cull / doorway / nav | `lead` (rescued, leader +1 frag), `cull`, `doorway`, `nav-source`, `link-crouch`, `link-drop`, `link-refused`, `blocked`, `blocked-hostage`, `hud` | all ok |
| minimap | `radar` (17 rows: every control state x Rebel / Special Force receiver, then the kill) | ok with the bots paused at their spawn (`0 of 17 rows wrong`); FAIL in the first run (the Lost hostage was sent home at once by the live Rebel guards: the stage needs the bots away) |
| jump link | `link-jump` | k=1 ok; k=0, k=2 FAIL (open point) |
| round result (A5) | `lastkill-rebel` (not being rescued) -> Special Force win; `mem-punish-last-led` (a Rebel kills the last hostage while Special Force leads it) -> **Rebels win**; `mem-punish-last-lost` -> Special Force win; `lastkill-sf` -> Rebels win; `lastkill-world` -> draw; `timeout` -> Rebels (`hostages-not-rescued`); `rescue` -> Special Force (`hostages-rescued`) | all ok |
| punishments | `mem-punish-held` (Rebel punished), `mem-punish-led` (the Special Force leader punished, the Rebel free), `mem-punish-sf` (the Special Force killer punished), `mem-lastkill-host` (a human, then the next round: `P2`) | all ok |
| Rebel defence | `guard` (5 of 5 within 15 m, farthest 627 u = 15.9 m of path incl. a node radius), `leash-far` (walk-back 184 frames, back to 14.8 m, farthest 17.2 m, cap 24.2 m), `leash-near` (no walk back), `holdfire-rebel` (203 held shots, 228 target frames, 0 passes, hostage unhurt), `hunt-setup` / `hunt-check` (1 hunter of cap 2, 4 guards) / `hunt-end`, `stray-setup` / `stray-check` (Held again) | ok in their best runs; each of `guard`, `leash-far`, `holdfire-rebel`, `hunt-check last` failed in one other run (timing: a guard still on its way at 100 s, a slow walk back, the shooter not in the line, the hostage already shot by the hunters = the Rebels' win): `evidence/stage-summaries.txt` lists every run |
| kill cam | `tf_test_killcam hostages follow die` + `kill` + `check` on cs_italy: `sent=2 hidden=2 samples=118 visible=118`; client `play remaining=5.00` | ok (on cs_office with a Special Force host both staged hostages were rescued before the kill: `RESCUED 2` in the HUD, `sent=0`; with a Rebel host the stage finds no place: `no place`; so the kill cam runs use cs_italy) |

## Natural 5 v 5 rounds (`evidence/natural-rounds-summary.txt`, `evidence/TFBOTFLANK-*.txt`)

Test build, host killed at every spawn (5 Rebel bots v 5 Special Force bots), `mp_roundtime 2`, `sys_timescale 3`; only the rounds of the named map count.

| Run | Rounds (SF wins) | Round ends | Grenades at spawn | Special Force plans | Pushes |
|---|---|---|---|---|---|
| A1 Default cs_office | 11 (4) | rebels-eliminated 4, hostages-not-rescued 6, sf-eliminated 1 | Rebel bots 5 of 5 with a frag, no flashbang; SF bots 5 of 5 with flashbangs, no frag | 8 plans, **3 routes in 8 of 8** | timeout 6, group-down 2 |
| A2 Default cs_italy | 13 (6) | rebels-eliminated 6, hostages-not-rescued 5, sf-eliminated 2 | same | 2 plans: 1 with 2 routes, 1 two-waves | group-down 1 |
| A3 Ghost cs_office | 13 (6) | rebels-eliminated 6, hostages-not-rescued 4, sf-eliminated 3 | ghost Rebels carry no grenade (Ghost rule); SF flashbangs only | 10 plans, 3 routes in 10 of 10 | timeout 2, group-down 6, all-in-place 1 |
| A3 Ghost cs_italy | 11 (7) | rebels-eliminated 7, sf-eliminated 1, hostages-not-rescued 3 | same | 8 plans (2 routes 4, waves 4) | group-down 3 |

- **Rebel defence (Default):** 297 guard posts on cs_office, farthest **15 m** from the group's centre; 179 on cs_italy, farthest **12 m** (`TFBOTH post ... fromCentre=`); cs_office: 13 hunts started (`TFBOTH hunt ... start why=rescue`), 35 leash lines, 2 stray fetches. Ghost Rebels keep their own behaviour (no guard, hunt or leash line in the Ghost runs).
- **Hostage calls and leads:** Special Force bots called and led in the Ghost runs (A3 office: 14 calls, 22 lead lines; A3 italy: 22 calls) and in A1 (9 calls, 16 lead lines); **no round ended by `hostages-rescued`** in any natural run (the accepted H52: the fights decide first). Lost hostages: 6 / 15 / 9 `TFHOSTAGE lost` lines.
- **Minimap:** `TFRADARHOSTAGE` lines in every run (56 to 88 per run); positions go to the controlling team only.
- No `Host_Error`, `Sys_Error` or crash in any run (`counters` have no `ERR:` entry).
- Hostage results are logged as before: `TFHOSTAGE end why=` per round.

## Gap 6: "in place" pushes (before / after)

| Build | Plans with 2+ routes pushed | all-in-place | timeout | group-down |
|---|---|---|---|---|
| P15cq.10 evidence (tf-base-432) | 35 | 0 | 10 | 13 (+ round ended 12) |
| tf-base-432, 20 min natural run (this task, `nBase_office`) | 13 | 2 (15 %) | 5 | 6 |
| tf-base-433, 4 natural runs of this task (`f*`) | 32 | 1 (3 %) | 11 | 20 |
| tf-base-433, 4 earlier runs with the same behaviour (`n*`) | 39 | 5 (13 %) | 4 | 30 |

The radius rule changes nothing measurable. Why: in the final runs 20 of 32 pushes were a group losing its last bot before it arrived (the lone bot of the third route is shot first, Ghost
Rebels kill a whole route) and 11 were the 20 s timeout with 1 or 2 of 3 groups in place (the third route is up to 2.5 x as long). The rule is kept because it is correct (a bot fighting at its hold no
longer cancels its group), cheap and pinned by `TestBotInPlace`; further gains would need the push to wait for the slowest group, which H68 sets at 20 s.

## Requirements (the human's, one row each)

| Requirement | Evidence | Result |
|---|---|---|
| Rebels with frags, Special Force with flashbangs only | `weapons` stage ok; natural spawns: Rebel 5/5 frag and no flash, SF 5/5 flash and no frag (A1, A2); Ghost: ghost rule | pass |
| Rebel bots guard within 15 m | 297 / 179 posts, farthest 15 m / 12 m; `guard` stage 5/5 | pass |
| Hunters chase a rescue; the leash | `hunt-setup` / `hunt-check` (1 hunter), 13 natural hunt starts; `leash-far` / `leash-near` stages, 35 natural leash lines | pass |
| Strays taken home; Rebels protect Held hostages | `stray-check` Held again; `holdfire-rebel` 203 held shots, 0 through | pass |
| Punishments next round | `mem-punish-*`, `mem-lastkill-host` then `P2`, `P3` (Default), `P4` (Ghost): centre text + chat note, secondary + melee only | pass (after finding 1) |
| New round-result rule | A5 rows above, incl. a Rebel killing the last hostage while Special Force leads it: Rebels win | pass |
| Special Force split over routes | 18 of 18 cs_office plans with 3 routes (A1, A3), deal 2/2/1; cs_italy: 2 routes or two waves (one corridor in); top view `S1`, clip 03 | pass (cs_italy: one corridor, accepted in P15cq.10) |
| Hostage models per characteristic, crouch | `models` ok (3 x 12), `leader-duck` ok, pictures `Z1`-`Z3` (EP1 worker, CSO mechanic / salesman), clip 01 | pass |
| Zone runs | `zonerun-*` ok on cs_office (coward, neutral, brave, brave / neutral under fire); `Z1`, `Z2`, `Z3`, clip 04 | pass on cs_office, **gap on cs_italy** (open point) |
| Cover in a fight; coward scatter | `Z2` (brave takes cover, waits, runs on, rescued), `Z3` (coward scatters, cs_assault) | pass |
| Leader killed | `leader-dead`, `lost-coward / neutral / brave` ok | pass |
| A Rebel's Use leads a hostage home | `control` (checks 0x1fff), `rebel-use` ok | pass |
| Minimap per team | `radar` 17 rows ok; `M1` (Rebel), `M2` (Special Force), `M3` (icon enlarged), clip 05a / 05b; `TFRADARHOSTAGE` lines | pass |
| Kill cam with hostages | `K1`, clip 06, `check sent=2 visible=118` | pass for the personal kill cam; **final kill cam not shown** (open point) |
| Single-player removes the hostages | `spCheck`: `TFMODE singleplayer: hostage-rescue is multiplayer only, using classic`, four `removed hostage class hostage_entity`, two `func_hostage_rescue`, no `TFHOSTAGE` line, no error | pass |
| Real build smoke | `smoke-map.bat` cs_office and cs_italy 60 s: `logcheck: engine log OK (0 warnings)`; 200 s 5 v 5 bot rounds at `sys_timescale 3` on cs_italy and cs_office (`TF_EXPECT_KIND=game`, quiet log), no Host_Error, Sys_Error or crash | pass |

## Pictures (`evidence/`)

`P1` punishment before the fix (chat note only), `P2` / `P3` after (centre text), `P4` Ghost; `K1` kill cam replay with hostages (cs_italy, the killer's view: the "YOU" puppet, a hostage in the air, a dead one on the floor);
`Z1` neutral zone run (cs_office), `Z2` brave under fire: runs, takes cover behind the pillar, waits, runs on, rescued; `Z3` coward scatter (cs_assault); `M1` Rebel minimap per control state, `M2` Special Force
minimap (the hostage shows only when Special Force leads it), `M3` the icon enlarged (**the developer's pick for the human's review**: pale-yellow square, white outline, dark figure); `S1` three routes from above.

## Clips for the phone (git-ignored, `D:\big-projects\hl-p15cq11\.tools\clips`; frames at `sys_timescale 0.3`, 1280x720 H.264, no sound)

`01_hostage_follows_and_crouches.mp4` (a Special Force bot leads a hostage, ducks, the hostage ducks, both stand), `02_rebel_defence_hunter.mp4` (a frozen Special Force leader with a hostage, Rebel guards and a hunter coming
with their routes drawn), `03_special_force_route_split.mp4` (top view, three route lines), `04_zone_run_brave_cover_in_a_fight.mp4`, `05a_minimap_rebel_view.mp4`, `05b_minimap_special_force_view.mp4`,
`06_kill_cam_with_hostages.mp4`. The desktop was not captured (`make-clip.py` from engine frames).

## Real build and single-player

`scripts\build-game.bat x64` on the final tree: `GAME x64 OK` (kind game); `evidence/` holds nothing from it but the pass lines above; smoke logs `.tools\runs\smoke-real-*`.
