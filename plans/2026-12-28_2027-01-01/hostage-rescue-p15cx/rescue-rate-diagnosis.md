# P15cx: why Special Force bots rescue almost no hostages (diagnosis, architect, 2027-01-01)

- **Question (human, 2027-01-01):** "in hostage rescue game play, Special force must do the best to rescue the hostages"; "Special Force must be
  more aggressive because the only way they can win the game is to bring hostages to rescue zone or kill all rebels". He cares about the final result.
- **Observed:** task 70's natural rounds rescued 0 hostages in 9 rounds, task 71's 1 hostage in 1 of 8 rounds (cs_italy, cs_italy_cz, cs_office, Default).
- **Read:** the evidence of tasks 69, 70, 71 (`evidence.md`, `evidence/*`) and the **raw engine logs** behind them in the task-70/71 worktree
  (`D:\big-projects\hl-p15cx2\.tools\runs\`, git-ignored, may be deleted with the worktree): task 70 = `final_cz_after.log`, `final_it_after.log`,
  `final_it_ghost.log`; task 71 = `nat3_cs_italy.log`, `nat3_cs_italy_cz.log`, `nat3_cs_office.log`. Code at PrimeXT `tf-base-480`
  (`server/bot/tf_bot_hostage_run.cpp`, `tf_bot_attack_run.cpp`, `tf_bot_flank_run.cpp`, `game_shared/bot/tf_bot_hostage.cpp`, `tf_bot_escort.*`,
  `server/npc/npc_hostage.cpp`, `game_shared/tf_hostage_lost.*`). Nothing was run and no code was changed.
- **Time in the logs:** most bot lines carry no clock. Times below come from the nearest line that has one (`TFBOTCHAT`, `TFANIM`, `TFVMANIM`,
  `TFEDICTS`, `TFKCREC`) and from the 5 s cadence of `TFBOTH rescuer-walk`; they are accurate to a few seconds.

## 1. Summary

The rescue fails mostly for **mechanical reasons in the bot code**, not for lack of aggression and not because the hostages follow slowly:

1. **The rescuer gets stuck collecting hostages** (task selection thrashes between two hostages, or between "collect" and "lead", every think; a
   hostage 2.6 to 7 m away that the bot cannot walk up to is retried for the whole round). This alone ate the whole round in 3 of the 15
   complete rounds and 40 s in a fourth.
2. **On cs_italy and cs_italy_cz a led group can never be rescued while the leader stands still**: their only zone is a 128 u (3.25 m)
   `info_hostage_rescue` box; the leader stops inside it and his followers stand 4.1 to 4.3 m behind him, outside it. The one round that brought
   4 hostages to the zone stood there about 60 s and lost on elimination; 2 hostages were rescued the moment the leader walked off after the round ended.
3. **Leaders die on the 150-216 m walk**, and their hostages, Lost, are shot by Rebels seconds later: 9 of the 13 follow sessions that ended inside
   a round ended with `why=leader-dead`.
4. **Rescuers leave the hostages to fight** (the general fight, hunt and grenade tasks run for a rescuer before he leads): rescuers 57 to 79 m from
   the hostage start 30 s after Live, 8 rescuers and 3 leaders dead in the after-runs.
5. **The 20 s wait for a clear route (H138) is a fixed 20 s delay:** a route is clear only when an attacker reached within 10 m of its zone end
   (H149), 150-216 m away, so 34 of 40 rescuer route picks were `why=waited`, 6 half-clear, **0 best-clear**. It costs up to 20 s per round, much
   less than items 1-4.

And the evidence **under-measures** what tf-base-480 does:

- the natural rounds of tasks 70 and 71 ran **without P15cx.1** (task 69: the run-ahead to a zone a hostage sees, H144-H147), which would end
  item 2 in the quiet case;
- the clock was **3:00** (tasks 70 and 71) or **1:30** (task 69, task 70's "before" and Ghost runs), not the real **5:00**: one task-71 round
  ended on the clock 4 s after the leader reached the zone with 4 followers;
- the teams were **6 Special Force (5 bots + an idle host) against 4 Rebels** from round 2 on, and the host could not be targeted, so Special Force
  could never be eliminated.

Special Force won 7 of the 15 complete rounds, **all by eliminating the Rebels** (5 of them in 30-80 s), none by rescue.

## 2. Measurement artefacts (not causes)

| # | Artefact | Evidence | Effect on the numbers |
|---|---|---|---|
| M1 | **Round clock 3:00 or 1:30 instead of 5:00.** | `natural.cfg` (task 71) and `p15cx2_after.cfg` (task 70): `mp_roundtime 3.0`; task 69 `mp_roundtime 1.5`; the Ghost run of task 70 ended `hostages-not-rescued` at `t=90.0`. The real game: `mp_roundtime 0` = 5:00 for Default and Ghost on `cs_` (`tf_game_mode::DefaultRoundMinutes`). | 5 of task 71's 8 rounds ended on the 180 s clock. cs_italy_cz round 2: the leader (4 followers) reached the zone at about 176 s (`TFVMANIM t=358.8`, round live at 183.0, his spectated eye stopped at (-741 -1934)). Ghost cs_italy round 2: leader at 101 of 208 m when the 90 s clock ran out. Both are rescues a 5:00 round could have finished. |
| M2 | **The natural runs of tasks 70 and 71 did not include P15cx.1.** | The logs hold the hold reasons that P15cx.1 (`7d969238`) removed: `hold why=sf-near` 25 / 27 / 44 lines and `round-start` in `nat3_*.log`, `sf-near` 5 in `final_it_after.log`; the P15cx.1 reason `not-seen` appears 0 times. `nat3_*.log` were written 05:33-05:48, before task 71's branch took P15cx.1 in. `tf-base-480` (P15cx.1 + 70 + 71 together) has **never been measured** in natural rounds. | The run-ahead of a led hostage that sees a zone within 50 m (H146) was absent: exactly the case of item 2 (and of task 70's cs_italy round 1). The figures "0 in 9" and "1 in 8" are for code that is no longer the game. |
| M3 | **Teams 6 v 4, the host untargetable.** | `TFROUND start round=2 players=10 rebels=4`; `TFBOTH roles ... players=6` with `bots=5`; the cfgs run `jointeam 2; god; notarget` (round 1: the host joins late, dies on the team change: `Linh Nguyen died`, 4 SF bots v 5 Rebels). | Special Force had one more bot than the Rebels from round 2. With the host alive and `notarget` the "every Special Force player dead" row could never fire, so the rounds Special Force was losing ran on to the clock instead. Neither hides a rescue; the result mix is not a 5 v 5 mix. |
| M4 | **Small samples, cut rounds.** | 15 complete rounds over 6 runs, plus 3 rounds cut by the run's end (`end None` in `natural_*.txt`, `summ3.py` durations negative after round 1). | Percentages are not meaningful; the causes below are each seen in a traced round, which is what matters. |
| M5 | `summ3.py` counted `TFHOSTAGE rescued` lines only between `live` and `end`. | `final_it_after.log` round 1: 2 hostages rescued at about 163 s, after the round ended at 160.5 s (`target-reached kind=rescued count=2 target=2` with no round effect). | Task 70 reported 0 rescues correctly; the post-round rescue is the clue to item 2. |

## 3. Round by round (the 15 complete "after" rounds)

| Run (task) | Round, result | Hostage timeline | Why no rescue |
|---|---|---|---|
| cs_italy_cz (70) | R1 SF `rebels-eliminated` 122 s | rescuer slot 4: 1 follower, then 25 s on hostage 315 **112 u away**, `unreachable (no progress for 25 s)`; he died, both followers Lost, 313 shot by a Rebel; the replacement waited 51.6 s and never led | collect stall (C1b), leader death (C3) |
| cs_italy_cz (70) | R2 Rebels `hostages-killed` 105 s | 2 rescuers each led 2 (wait 20 s, `why=waited`), walked 171 / 179 m of 211 m at 3.1-3.3 m/s; at the zone end the P15cv.5 zone holders shot the leader and 311, 324 | leader death at the zone (C3); P15cv.5 holders, replaced by task 71 |
| cs_italy (70) | R1 SF `rebels-eliminated` 160 s | follow at about 22 s (after the 20 s wait), 4 followers, 183 m in about 65 s of walking (2.8 m/s), at the zone at about 95 s; **22 `lead-wait in-zone ... lag=159-160` lines**: 4 followers 4.1-4.3 m behind the leader (`follow-stats stand-behind=4.3 / 4.1`), outside the 128 u box, for about 60 s; at round end the bot turned to hunt, walked off, 2 followers passed through the box and were rescued (`rescued=2/2`, 163 s) | small zone (C2) |
| cs_italy (70) | R2 SF 47 s, R3 SF 51 s | R3: 2 rescuers with 2 followers each, 0.2-0.4 m walked | eliminated before a rescue was needed |
| Ghost cs_italy (70) | R1 Rebels `hostages-killed` 41 s | no follow; P15cv.5 ghost hunters killed 2 at the spawn | the old ghost rule (task 72 replaces it) |
| Ghost cs_italy (70) | R2 Rebels `hostages-not-rescued` **90 s** | slot 2 led 2, 101 of 208 m at 2.9 m/s; slot 4 led 2, 0 m in 35 s (1 lead/goto flip) | clock 1:30 (M1) |
| cs_italy (71) | R1 Rebels clock 180 s | rescuer 4 collected 2 by about 30 s, then **`goto 89` / `goto 101` alternated every think** (two hostages 5-7.5 m away by straight line, not reachable), mixed with `lead 90`: route walk 5 -> 28 m in the round | collect thrash (C1a) |
| cs_italy (71) | R2 SF 79 s | rescuers 2 and 4 went to fight (`task=fight`, `hunt`, a flashbang that blinded slot 2, `retreat`), at 30 s 66 m from the hostages, slot 4 died 77 m away; no follower | rescuers leave the hostages (C4) |
| cs_italy (71) | R3 Rebels `hostages-killed` 156 s | slot 8 died at about 30 s 73 m away (fight), slot 10 79 m away; replacement slot 6: first follow 66 s, 4 followers only at 107 s (goto thrash 115 / 116 / 117 at 1.5-7 m), led 109 m in 40 s (2.7 m/s), `lead-fight` at 16-19 m, died at 152 s; 4 Lost (`cover=none: it crouches where it stands`), 2 shot within 4 s | C4, C1a, C3 |
| cs_italy_cz (71) | R1 Rebels clock 180 s | rescuer 4: 2 followers at about 16 s, then **263 flips `lead 313` <-> `goto 312`** (312 is 7.7-8.0 m by straight line, right at the 8 m `kCollectRange`, 21-35 m by path, `no-progress` and `reroute`), `rescuer-walk along=3.4` 21 times | collect thrash (C1a) |
| cs_italy_cz (71) | R2 Rebels clock 180 s | rescuer 2: 2 followers at 2 s, 4 at about 26 s (wait 20 s), `lead-fight` at 45 s, 153 m at about 165 s, at the zone at about 176 s; 2 other rescuers died and were replaced | clock 3:00 (M1); the small zone (C2) would come next |
| cs_office (71) | R1 SF 31 s, R3 SF 44 s | - | eliminated before a rescue was needed |
| cs_office (71) | R2 Rebels clock 180 s | rescuer 2 (group 1): 25 s against hostage 312 **102 u away, `direct=1`** (`unreachable`), then led 313 104 m and rescued it at about 86 s (1 of the 2 needed), then `hunt`; rescuer 4 (group 0): cycled `goto 74` (264 u) / `goto 311` (250 u), 25 s each, `unreachable`, forgotten after 20 s, retried, for the whole round | collect stall (C1b) |

## 4. Causes, ranked by the round time they cost

### C1. The rescuer cannot finish collecting (real, the largest)

**C1a, thrash.** `DecideHostageTask` (`game_shared/bot/tf_bot_hostage.cpp`), branch "followers > 0": every think it picks the nearest callable
hostage within `kCollectRange` (8 m, **straight line**) and otherwise `LeadOut`. It has no hysteresis and does not use `keepEnt`
(the walk-target keep exists only in the no-follower branch). Two near hostages swap places as nearest, or one sits at 8 m and the leader moves
in and out of the ring, so the task changes every think; each change runs `m_follower.Clear()` and `RemoveMissionTasks()`
(`tf_bot_hostage_run.cpp`), the path is re-planned and the bot hardly moves. Evidence: cs_italy_cz R1 263 lead/goto flips, `along=3.4` for 150 s;
cs_italy R1 `goto 89`/`goto 101` alternation for about 110 s; cs_italy R3 40 s to collect 4.

**C1b, a near hostage the bot cannot walk up to.** A call needs the bot within `kCallStand` 1.6 m (`HostageMoveStep` stops at 0.8 x that). The
direct test traces `ignore_monsters`, so a follower or another hostage in the way is not seen; a stall is given up only after `kGotoGiveUpS`
25 s, forgotten after `kUnreachableForgetS` 20 s, and the give-up clock restarts at every target change (`m_gotoEnt != m_hostageEnt`), so in a
thrash it never fires. Evidence: cs_office R2 (102 u with `direct=1`, 250 u, 264 u: about 165 s of two rescuers), cs_italy_cz R1 of task 70 (112 u).

**Why it matters more next:** P15cy (H159, H160) scatters the hostages one by one 10-25 m from Special Force, so every rescue becomes several
collect walks; C1 will be hit in more rounds, not fewer.

### C2. The leader stops in a small zone with the file of followers outside it (real; cs_italy, cs_italy_cz)

`HostageLeadStep` stops the leader (`lead-wait in-zone`) when he is in the zone and within `kZoneStandDist` 28 u of his spot; on a zone with no
waypoint inside (cs_italy, cs_italy_cz: one `info_hostage_rescue`, 128 u box) the spot is `ApproachSpot`, on the far side of the box. The
comment expects the followers "1.5 to 3 m behind him, so well inside"; measured, they stand **4.1-4.3 m** behind (`follow-stats stand-behind`),
the strict-follow file of up to 4 (1.5 m + 1.1 m each) is longer than the box. Nothing makes the leader move again, so the group waits forever.
P15cx.1's run-ahead (H146) lets a follower run the last metres alone when it is **safe** (no fight within 15 m for 3 / 5 / 8 s, no Rebel seen);
it was absent in the evidence (M2) and does not help in a fight at the zone, which is exactly what task 71's zone alarm creates.

### C3. Leaders die on the long walk and their hostages are shot (real behaviour)

9 of 13 finished follow sessions ended `why=leader-dead` (`follow-stats`); 3 leaders and 8 rescuers died in the after-runs. The routes are 155-216 m;
a leader with followers moves at 2.2-3.3 m/s when he moves (`rescuer-walk` progress), i.e. 50-95 s in the open per trip, and he stops for a
`lead-fight` at 15-19 m. When he dies the hand-over (H104, nearest Special Force member within 10 m in sight) seldom finds anybody (attackers are
ahead on their routes, the second rescuer is on his own group), the hostages are Lost, crouch where they stand, and a Rebel kills them within
seconds (cs_italy R3: 4 Lost at 152 s, 2 dead by 156.5 s, Rebels win).

### C4. Rescuers leave the hostages to fight before they lead (real)

Until he has followers a rescuer runs the general fight code: `task=fight`, `hunt`, grenade throws, `retreat` when flashed. Measured: rescuers
65.7, 57.2, 74.5 m from the hostage start at Live + 30 s (`TFBOTFLANK at30`), deaths `role=rescue dist=73.1 / 77.3`; each death costs the 2 s
replacement plus a 40-80 m walk back. (Note H148's target, "no non-rescuer within 15 m at 30 s", passes while the rescuers themselves are far away.)

### C5. The 20 s wait for a clear route (H138, H149) is a fixed delay (real, small)

`PickRescueRoute` waits while no route is Clear or Half-clear; Clear needs an attacker within 10 m of the zone end (H149), which an attacker cannot
reach in 20 s on a 150-216 m route. Route states in all six after-runs: 2 Clear, 14 Half-clear, about 100 Unsafe transitions; the rescuer picks:
34 `why=waited`, 6 `half-clear`, 0 `best-clear`. The wait holds only a rescuer who already has followers (`RescueRouteStep`, `choice == -1`), so
it overlaps the collect time; its real cost is 0-20 s per round. Related bug: the **middle hold** (`RescuerMayPassMiddle`) restarts its timer
(`m_rescueWaitStart = -1`) whenever the leader drops more than 3 m back from the route's middle, so it can hold forever: cs_office R4, 26
`rescuer-wait at=middle` lines with `waited` cycling 0.1-6.5 s (about 100 s).

### Not causes (measured)

- **Hostage follow pace:** `follow-stats lag-avg` 0.2-1.4 m, `lag-p95` 1.0-6.75 m for the sessions that were not ended by a leader death;
  `lead-pace pace=walk` 0-4 times per lead. A leader with followers covers 2.2-3.3 m/s against a run of 3.75 m/s.
- **The Rebel ambush (task 71) as such:** no zone alarm fired in a natural round because nobody led hostages to within 30 m of a zone; the
  ambushers' kills are part of C3.
- **Long routes** are a fact of the maps (P15cy keeps them: Special Force always at the far spawn, H161, hostages at least 40 m by route from a
  zone, H164). With 5:00 and items C1-C4 fixed a 150-216 m trip (60-95 s) fits; with 3:00 and C1 it does not.

## 5. Fixes, ranked (expected effect; decision impact)

| Rank | Fix | Expected effect | Changes an approved decision? |
|---|---|---|---|
| 1 | **Collect without thrash** (`DecideHostageTask`, followers > 0): keep the chosen collect target (as `keepEnt` does without followers), hysteresis on the ring (enter 8 m, leave 10 m), measure the ring by **path** (skip a hostage whose path is over 12 m or over 2 x its straight distance), and a **collect cap** (8 s after the first follower: lead out with whoever follows; the rest is the second rescuer's or a later trip's). Keep the goto give-up clock per hostage (not restarted by a switch), give-up 8 s, forget 30 s. | Removes the whole-round stalls (cs_italy R1, cs_italy_cz R1) and most of the 40 s collect of cs_italy R3: 3-4 of 15 rounds get a lead that starts 30-150 s earlier. Essential before P15cy scatters the hostages. | No. H138 already says "they leave with the hostages that follow (no wait beyond today's 6 s)"; this makes the code do it. Self-tests: new `TestDecideHostageTask` cases (two near hostages, the 8 m edge, the cap); existing cases unchanged in intent but **an existing test may need a new expectation** where it pins "nearest within 8 m first" - check before implementing. |
| 2 | **Call from where the walk stalls:** a goto that gains less than 0.5 m in 2 s with the hostage in sight within 15 m calls from there (same rolls as a human, H15-H19; within 2 m always follows); trace the approach with monsters so a body in the way counts. | cs_office R2 kind: a rescuer no longer loses 25 s per blocked hostage (about 165 s there); with brave 80 %, neutral 50 %, at most a few seconds per hostage. | No (the call rules and rolls are unchanged; bots still do not cheat). |
| 3 | **Finish in a small zone:** when the followers' file is longer than the zone depth at the leader's stop (or after 3 s of `lead-wait` with a follower outside the zone), the leader walks **through** the zone and on, 1.5 + 1.1 x (followers - 1) m past its far edge (or back and forth across it), so the file passes through the box; rescue happens on entry as today. | cs_italy / cs_italy_cz: every bot-led group that reaches the zone is rescued, also under fire (P15cx.1's run-ahead covers only the safe case). In task 70's cs_italy R1 the round would have been won by rescue at about 95 s. | No (the strict-follow file H96-H104 is kept; only the leader's last steps change). Self-test for the stop point; a live stage on cs_italy with 4 followers. |
| 4 | **Middle-hold timer fix:** the wait at the route's middle adds to the 20 s already waited and never restarts; at most 20 s in all (as H138 says). | Removes the endless middle hold (cs_office R4, about 100 s). | No (bug against H138's "at most 20 s"). |
| 5 | **Measure tf-base-480 properly before and after 1-4:** `mp_roundtime 0` (5:00), real 5 v 5 (`tf_bot_quota 10`, the host a team-less spectator: H134 then keeps him out), complete rounds (about 3 per map, the human's "go faster"), cs_italy, cs_italy_cz, cs_office, Default; report rescues, SF wins by rescue / by elimination, the round time of each rescue, and the per-round reason table of section 3. | Gives the real starting point (M1-M3 change the numbers in both directions). | No. |
| 6 | **Rescuers stay on the hostages:** before he leads, a rescuer fights only an enemy within 15 m or one that hit him in the last 2 s, does not hunt, chase or throw at range, and returns to the hostage group (a leash like the holder's 8 m `LeashAllowsChase`). | Rescuers reach the hostages in the first 10-20 s instead of dying 60-80 m away (cs_italy R2, R3): fewer replacements, earlier leads. | **Ask the human:** H139 says "no other aggression change (no change of the general fight code)"; this is a role leash, not a fight-code change, but it makes rescuers less aggressive while the attackers stay as they are. |
| 7 | **Drop the 20 s wait** (lead out as soon as the collect ends, on the best-valued route; the junction re-route of H138 stays) or shorten it to 5 s; optionally redefine "clear" (H149) as "an attacker is on the route ahead of the rescuer and no Rebel contact within 15 m of it in the last 10 s". | Up to 20 s earlier per lead (the wait overlaps collecting, so 0-20 s measured). With H149 as it is, Clear practically never happens on these maps, so the wait never chooses anything. | **Yes: H138** (20 s hold) and, for the second part, **H149** (what is clear). Needs the human. |
| 8 | **Protect the leader on the walk:** the second rescuer (5+ players) walks with the first as a close guard (2-6 m behind, fights for him) instead of fetching the same group separately; and/or the hand-over radius (H104) 10 m -> 20 m; and/or a leader with followers does not stop for an enemy beyond 10 m (H111 stops up to 2 s within 15 m). | Fewer `leader-dead` endings (9 of 13 now), fewer Lost hostages shot; the largest remaining lever once 1-4 are done, but behaviour-tuning, so its effect is uncertain (H52). | **Yes: H136** (what extra rescuers do), **H104** (10 m hand-over), **H111** (leader fight stop), depending on the option. Needs the human. |

Not recommended: a faster hostage (the follow pace is not the bottleneck), or changing the route search again (the route record of H158 works:
`route-cand ... value` moves as designed; the problem is what happens on a route, not which one).

## 6. Order

Fixes 1-4 are bugs against the approved rules and can be one task (Special Force rescue mechanics), done **before task 74** (P15cy makes C1
more frequent) and measured with fix 5's protocol. Fixes 6-8 wait for the human; the measurement after 1-4 tells whether they are still needed.
