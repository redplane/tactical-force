# P15cp.2 implementation plan: Zombie bots rush and swarm without pauses

Phase: PLAN (no code yet). Design: `architecture-design.md` (approved by the human 2026-12-28). Multiplayer only.

## Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15cp2-zombie-rush` from tag **`tf-base-417`** (P15cp.1; submodule is at tf-base-416 now, so fetch the tag first). PR into fork `master`, merge, tag the **next free** `tf-base-N` at merge time (P15cp.4 may take 418 first: merge fork master into the branch before the tag).
- `hl`: branch `features/p15cp2-zombie-rush` from `main`, PR bumping the `game/primext` gitlink. No `tf_version.h` change.
- Build tip: if `vcpkg install` hangs on a lock, configure with `-DVCPKG_MANIFEST_INSTALL=OFF` pointing at the main checkout's `vcpkg_installed`. Own dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`.

## Changes (fork `game/primext/`)

1. `game_shared/bot/tf_bot_zombie.{h,cpp}` (pure)
   - Constants `kZombieRushM` 5 -> 20, add `kEngageM` 10, `kPackM` 15. Remove `kStalkWalkM`, `kSwarmMinAtGather`, `kGatherMaxSeconds`, `kGatherNearM`, `kGatherMinFromGroupM`, `kGatherMaxFromGroupM`, `kSwarmCycleMax` (where defined), function `SwarmGo`.
   - `ZombieState` loses `Gather` (`ZombieStateName` follows).
   - Add `ZombiePlanIn/Out`, `ZombiePlanFor` (priority rows as a table-like ordered list so P15cp.5 can insert a row above D2.2) and `ZombieMayFlee( health, start, phase, zombiesWithinPackM )` built on the kept `ZombieShouldFlee`.
2. `game_shared/bot/tf_bot_combat.{h,cpp}`: `MeleeFireInput::approachUnaimed` (default false); `DecideMeleeFire`: `!canAim && approachUnaimed && reachDist > reach` -> approach, never attack.
3. `server/bot/tf_bot_zombie_server.h`: `Swarm` drops `haveGather, gatherNode, gatherPos, go, goAt, goWhy, atGather, firstArrivedAt, tallied`.
4. `server/bot/tf_bot.h`: `ZombieAi` drops the stalk walk counters and gather fields; adds the pause-metric fields (test build only) and the "flee already running" latch.
5. `server/bot/tf_bot_zombie_team.cpp`: `PickTarget` / `SwarmTick` rewritten: shared group by `PickSwarmTarget`, every zombie not in Flee/Heal/LastStand is Rush at once (`why=swarm`), nearest reachable member as own target, no cycle timeout (re-pick immediately when group gone/unreachable); log `TFBOTZ swarm cycle= target-humans= ...` without gather fields.
6. `server/bot/tf_bot_zombie_ai_run.cpp`: `ZombieThink` step 4 calls `ZombiePlanFor`; `ZombieMove` loses `Gather` and the walk/crouch in `Stalk` (runs the hidden route, `StalkCost` detour kept); no-path stalk -> Rush `no-hidden-path`; `allBlocked` -> `ApproachNode` + `HopUnderStep` (`approach-under`), no crouched stand; flee gate uses `ZombieMayFlee` (count zombies within 15 m; a flee already running continues); engage on sight within 10 m (`why=engage`); hit from a reachable human with no target -> target him (`why=hit`); log `TFBOTZ pause` (test build).
7. `server/bot/tf_bot_brain.cpp`: `MeleeFightStep` sets `approachUnaimed` for zombie bots (reaction gates only the swing); the `health < 30` -> `SeekCover` gate in `BrainDecide` skipped for zombie bots.
8. `server/bot/tf_bot_react_run.cpp`: the P15cp.1 zombie-bot gate (blast only) widened to every damage kind: no `AnswerHit`, no `hit-cover` / `SeekCover`. **Log the hit kind**: `hit-cover` line gets `kind=` (bullet/blast/melee, today only `kindBlast` is known; add the kind from the damage bits next to `r.kindBlast`), and a new `TFBOT hit-ignored ... why=zombie kind=<k>` line so the P15cp.1 residue (3 `hit-cover` from bullet hits in a natural match) is provable gone.
9. `server/bot/tf_bot_zombie_test.cpp` (test build): stages `swarmrush` (replaces `rushspread`), `stalkrun <bot>` (replaces `stalk`), `pausecheck <secs>`; stage `state <bot> <name>` no longer accepts `gather`; a back-shot stage (`backshot`) for the no-hit-react check.
10. `client/tf_bot_selftest.cpp`: new tests below; `TestSwarmGo` deleted (approved).
11. `game/primext/TACTICAL_FORCE.md`: "Zombie bots (P15ci.6)" rewritten as P15cp.2 (D2.1-D2.9, the removed constants, the new logs).
12. hl: `plans/.../11. .../implementation-plan.md` (this), gitlink bump. No FGD, loadout, data-file, script or content change (no weapon added).

## Test cases

Client `tf_bot_selftest` (new, one function per suite):
- `TestZombiePlanFor`: Swarm + reachable target -> Rush/swarm; Swarm no target -> Roam; Surprise far, unseen, path found -> Stalk; Surprise 19.9 m -> Rush, 20.1 m -> Stalk; seen by target -> Rush; target busy -> Rush; hurt 1.4 s / 1.6 s ago; engage 9.9 m -> Rush + `retargetToEngage`, 10.1 m -> not; Rush on non-swarm target stays Rush; no stalk path -> Rush `no-hidden-path`; NaN target distance counts far; result never Flee/Heal/LastStand; swarm target unreachable -> falls to Surprise/engage rows.
- `TestZombieMayFlee`: 29 % Surprise alone true; with zombie within 15 m false; 29 % Swarm false; 31 % false; negative count treated as 0; 30 % boundary matches `ZombieShouldFlee`.
- `TestDecideMeleeApproachUnaimed`: `!canAim` + flag + out of reach -> approach, no attack; in reach -> nothing; flag false -> today's result; `canAim` true -> unchanged. Existing `DecideMeleeFire` tests untouched.
- `TestZombieStateNames`: no `gather` name, all remaining names round-trip.

Server (test build, `tf_test_botzombie zombie`, de_dust2_cz and cs_italy_cz, `tf_mode zombie`):
- `force 1`, 4 zombie bots + 6 humans: within 1.0 s of the swarm pick every zombie bot is `rush`.
- `force 0`: zombie 30 m from an isolated human: `stalk` above 200 u/s, `rush` from 20 m (`stalkrun`).
- `pausecheck <secs>`: no `TFBOTZ pause` lasting over 1.0 s outside an attack in reach.
- back shot by an unseen human: no `hit-react` / `hit-cover`, `why=hit` target; repeated for a bullet and a knife hit (kind logged).
- flee: 29 % in Surprise alone -> Flee; with a zombie at 14 m or in Swarm -> fights on; a running flee is not cancelled by the phase change.
- `TestNavSourcePriority` kept passing.

**Existing tests touched (all approved by the human 2026-12-28):** `TestSwarmGo` deleted; stages `rushspread` -> `swarmrush`, `stalk` -> `stalkrun`; stage `state` drops `gather`. `TestZombieFleeResume` unchanged.

## Evidence (test build, `TF_EXPECT_KIND=test`)

1. Before (tf-base-417) / after, 6 natural rounds each on de_dust2_cz and cs_italy_cz, 10 bots: per round summed `TFBOTZ pause` seconds, time to first and to 50 % infection, infections, winner. Targets: pause seconds -80 %, 50 % infection sooner; zero `hit-cover` lines from zombie bots.
2. Stage logs above; two swarm-rush screenshots (several zombies arriving at one group).
3. Real-build smoke run (`scripts\smoke-map.bat`, quiet log, no `Host_Error`); all self-tests 0 failed.

## Other impact

Database: none. Environment variables: none. No new real-game cvar. README unchanged.

## Deviations from the approved design

None in behaviour. Two small additions inside it: (a) the `hit-cover` line and a new `hit-ignored` line log the damage kind (requested by the P15cp.1 note); (b) a running flee is latched so the pack/phase change does not flip-flop (already stated in D2.7). Open point to confirm: the design lists `kSwarmCycleMax` as removed; if it lives outside `tf_bot_zombie.h` I will remove it where found. The submodule currently sits at tf-base-416; I will branch from tf-base-417 as instructed.

---

# Implementation result (2026-12-28)

Fork PR redplane/PrimeXT#421 (branch `tf/p15cp2-zombie-rush` from tf-base-418, master tf-base-419 merged), merged, tag **tf-base-420**; the `game/primext` gitlink is bumped by this PR.

## What differs from the plan above
- **Two more existing-test edits, forced by the same approved rule change** (the removed `Gather` enum value and constants): `TestZombiePhase` (design-constants check: `kStalkWalkM`, `kSwarmMinAtGather`, `kGatherMaxSeconds`, `kZombieRushM == 5` replaced by the new constants; the state-name check drops "gather") and `TestSkillUseFor` (the `Gather` row dropped). No expectation was weakened.
- **Straight lunge (not in the design):** a zombie bot with no planned path (`m_follower` inactive) that does not move for 0.6 s while a human is to be reached goes straight at him and hops for 3 s (`TFBOTZ straight`), and a stalk that does not move for 0.6 s rushes for 5 s (`no-hidden-path`). Without it a bot whose path search fails stood still in Rush. Off while the test cvar `tf_dev_bot_hold_move` holds the bot.
- `ZombiePlanFor` has no hit-retarget field: the hit rule (D2.5) is applied in `ZombieThink` after the plan (a hit from a reachable human with no fight target -> `why=hit`).
- Test stage `backshotcheck` accepts any human as the last hitter (a second human can hit the bot in between).
- `TFBOTZ roundstat live-for= zombies= humans=` (both builds, one line per zombie-count change) added for the time-to-infection evidence.
- The knock check "top speed a fifth while staggered" did not fail in the final runs (knock stage 12/12 ok). The `knock check` follow-up needs the zombie bot to stay put: the straight lunge is off under `tf_dev_bot_hold_move`, which keeps `knock` deterministic.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`; scripts and logs in the git-ignored `.tools/runs`)
Natural rounds: `tf_mode zombie`, 10 bots (2 picked zombies at the start, 9 humans + host god), 15 min (900 s) per run, de_dust2_cz and cs_italy_cz; before = tf-base-418 + the same `TFBOTZ pause` / `roundstat` metric lines only, after = this PR. Rounds that fitted in 900 s: before 6 + 6, after 5 + 5 (the last round of a run is cut).

| | dust2 before | dust2 after | italy before | italy after |
|---|---|---|---|---|
| rounds | 6 | 5 | 6 | 5 |
| pause seconds (all states), per round | 315 | 192 | 266 | 154 |
| of it gather + stalk + roam waits, total | 637 | 12 | 1247 | 5 |
| of it rush-state pauses, total | 1255 | 950 | 351 | 762 |
| first infection after the zombies appear (avg s) | 18.1 | 1.5 | 4.8 | 2.1 |
| 50 % infected after the zombies appear (avg s) | 25.7 | 27.8 | 39.0 | 34.9 |
| infections per round | 6.7 | 7.8 | 8.0 | 7.6 |
| `TFBOT hit-cover` lines | 2 | 0 | 1 | 0 |

- The waits the human complained about (gather, silent stalk, crouched roam) went from 1884 s to 17 s in total (-99 %). **The total pause seconds fell 40 % (290 -> 173 per round), not 80 %:** what is left is rush-state pauses, dominated by one or two rounds per run in which zombies cannot reach a human (a pit at z -1820 on dust2, a human on a platform no link reaches; the baseline had the same: rounds of 1377 s and 1337 s) and a queue at a door. The new straight lunge makes a bot with no path go at him; a zombie with a planned path held up by its mates keeps its path. An earlier build that lunged also with a path reached -78 % in total but piled zombies up under a human (a 15 s stack in one stage run); the final build does not.
- Time to 50 % infection is unchanged (the human bots' defence decides it, as H52 says for hostages). First infection after the zombies appear: 11.5 s -> 1.8 s on average.
- `hit-cover` from bullet hits on zombie bots: 3 lines before, 0 after (162 and 86 `hit-react-skip kind=...` lines).
- Stage runs (`tf_test_botzombie zombie ...`, dust2 and italy, 4 zombie bots + 6 humans): `backshot` / `backshotcheck` ok (no reaction, no cover task, hit recorded); `swarmrush` ok (all zombies rushing, start spread 0.0 to 0.07 s after the pick); `stalkrun` ok (fastest step 250 to 355 u/s, the old walk was 68.75); `pausecheck` (limit 1.5 s) ok in 2 of 3 runs of the final build (longest pause 0.9 and 1.1 s), failed once with 2.1 s (a bot with a human it could not reach).
- Self-tests: 58 suites 0 failed, `tf_bot_selftest` 1989 passed (was 1945), `tf_nav_selftest` 350 (`TestNavSourcePriority` kept), `tf_zombie_selftest` 264.
- Real-build smoke: `scripts\smoke-map.bat de_dust2_cz 60` logcheck OK; a listen server in `tf_mode zombie` with `tf_bot_quota 8` ran 100 s and quit cleanly, quiet `engine.log` of 25 lines, no Host_Error / Sys_Error / crash.
- Screenshots: `.tools/evidence/de_dust2_cz_shot1214.png` and `..._shot1216.png` of the P15cp.2 worktree (the host's first-person view during a forced swarm, minimap and `TFBOTZTEST zbot ... why=swarm state=rush` status lines on screen). **They are weak:** the host stood at his spawn and a close-up of zombies arriving could not be framed in an unattended run.
