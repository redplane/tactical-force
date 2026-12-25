# P15cl.3 - implementation plan (Phase 1, awaiting approval)

Design: `architecture-design.md` (D1 to D5, contract section 8). Multiplayer only (Ghost match, Special Force bots).

## Human decisions (2026-12-25)
The human answered "Defaults OK" to every open question of P15cl.1 to P15cl.6. All defaults of L3.1 to L3.7 are accepted:
- L3.1 probe gap 4-8 s, 2-4 s for 20 s after evidence within 15 m, Easy x1.5.
- L3.2 probe point 3-15 m, seen, preferring behind / near evidence / narrow / not probed in 10 s, never near a teammate.
- L3.3 1 or 2 single shots (shotgun 1).
- L3.4 a hit on an unnoticed ghost also gives a team cue to Special Force bots within 20 m with a clear line.
- L3.5 a walking ghost seen within 10 m is no longer a locked-on target (cue / guessed-position fire only); focus only on a running ghost in sight within 10 m, or one that hit the bot in the last 1.5 s.
- L3.6 no probe below a third of the magazine; reload first; never below one spare magazine.
- L3.7 the bot stops for the shots; defuser, VIP and a bot in a fight never probe.

## Adjustments to the design after the merged work
- Branch `tf/p15cl3-sf-ghost-probe-fire` from the newest tag `tf-base-387` (the design was written at 379); fetch and rebase onto the newest tag before tagging.
- P15cl.2 (AimShot takes `distU`, `GhostSfAimConeDeg`, cut 0.70): the guess fire and probe shots call `AimShot` exactly as `GhostAttackFire` does now (the cut applies on top of the guess spread). Re-read the new `AimShot` signature at implementation and match the 3 existing call sites (`tf_bot_ghost_run.cpp` check/attack/fight).
- P15cl.4 and P15cl.1c touch `tf_bot_ghost_run.cpp` (ghost side flash-guess charge) and round rules: no overlap with the Special Force side functions I change; rebase conflicts expected only at file ends.
- Parallel P15cl.5 edits `tf_bot_ghost_run.cpp` / `tf_bot_ghost.{h,cpp}` (ghost side). To limit conflicts, my new pure rules go in a new file pair `game_shared/bot/tf_bot_ghost_probe.{h,cpp}` (not appended into `tf_bot_ghost.h`), and my server code in a new `server/bot/tf_bot_ghost_probe.cpp` where possible. Only the unavoidable edits (the `CheckPhase::Probe` enum value, `GhostCheckStep` hook, `GhostAttackFire`, `OnGhostDamaged`) land in the shared files, as small hunks. (Adding the new .cpp files to the CMake lists of server, client selftest and the shared lists.)
- No existing self-test check changes. Two existing P15cf.9 live scenarios (`check nocheck`, exact `check shots`) get probing switched off by their setup via `tf_dev_ghost_probe 0` (test-build cvar); the walk-in-sight scenarios keep their notice line (`NoticesGhost` unchanged). Any scenario that expected a focused fight on a walking ghost will be listed and re-expected (approved by L3.5).

## Changes (files)
Game code, fork `redplane/PrimeXT`, branch `tf/p15cl3-sf-ghost-probe-fire`:
- NEW `game_shared/bot/tf_bot_ghost_probe.{h,cpp}`: `GhostFocus`, `FocusFor`, `GhostFocusName`, constants, `ProbeGap`, `ProbePointIn`, `ScoreProbePoint`, `PickProbePoint`, `ProbeShots`, `ProbeAllowed`, `GuessRadius`, `GuessPoint`, `GuessBurst`. Pure, engine-free, NaN-safe.
- `game_shared/bot/tf_bot_ghost.{h,cpp}`: `CheckPhase::Probe` appended, `CheckPhaseName` returns "probe".
- `server/tf_ghost_server.{h,cpp}`: `IsRunning( pl )` (same test as `StepsHeard`, exposed).
- `server/bot/tf_bot_perception.cpp`: after `NoticesGhost`, apply `FocusFor`; Glimpse: no Seen entry, a `glimpse` cue (+-10 % of distance, at most one per ghost per `kCueGap`); during Attack a glimpse moves the point and resets the age.
- `server/bot/tf_bot.h`: probe ring (4 points, 10 s), `nextProbeAt`, evidence time/point, counters `m_gsProbes`, `m_gsProbeShots`, guess state.
- `server/bot/tf_bot_ghost_run.cpp` (+ new `tf_bot_ghost_probe.cpp` server side): Probe phase in `GhostCheckStep` (up to 24 nav nodes within 15 m via `NearestCandidates`, scored with world eye traces, picks one, turns, fires with the check mode / gap / friend-in-line / give-up rules, then Listen), reload instead of probe below `ProbeAllowed`, a cue during a probe ends it and starts a Check; `GhostAttackFire` uses `GuessPoint` per burst (`GuessBurst`, `kGuessGap`), age reset on a hit or glimpse; `OnGhostDamaged` sends the team cue (`kind=team`) to other SF bots within 20 m with a clear line.
- `server/bot/tf_bot_team.cpp`: record the Special Force death (position, time) as probe evidence.
- Test build only: cvar `tf_dev_ghost_probe` (default 1).
- `game/primext/TACTICAL_FORCE.md`: update the P15cf.9 bullet.
- Logs (both builds): `TFBOT ghost-probe`, `ghost-guess` (max 2/s), `ghost-cue kind=team|glimpse`.
- Parent `hl` repo: bump `game/primext` gitlink, this plan, evidence note (PR `features/p15cl3-sf-ghost-probe-fire`).
- No FGD change (no weapon), no database, no new environment variables, no version change.

## Test cases
`client/tf_bot_selftest.cpp` (new tests; none existing modified):
- `TestGhostFocus`: every NoticeWhy x running (Hit always Focus; Sight/Touch running Focus; Sight/Touch walking Glimpse; None None); names.
- `TestProbeGap`: Normal/Easy/Hard, evidence on/off, roll 0, 1, NaN.
- `TestScoreProbePoint`: each refusal (<3 m, >15 m, no line, near teammate, in teammate line, probed recently, NaN -> -1) and each bonus alone and combined, edges 3 and 15 m inclusive.
- `TestPickProbePoint`: n 0, all -1, ties, 3-best limit, roll 0 and 0.999, NaN roll.
- `TestProbeShots` (shotgun 1; roll <0.5 -> 1, else 2), `TestProbeAllowed` (30: clip 10 ok, 9 no; magazine 1: clip 1 ok; clip 0 no), `TestGuessPoint` (radius 16 at age 0, growth by 68.75 u/s, cap 120, NaN age -> cap, point inside disc for roll 0/1), `TestGuessBurst` per kind, `TestCheckPhaseNames` (probe).
`server/bot/tf_bot_ghost_test.cpp` (`tf_test_ghostsf`, test build): new checks `probe <min>`, `probepoint`, `teamcue <slot>`, `guess`, `focus <yes|no>` (walking ghost -> no, running ghost -> yes, hit -> yes), optional `probe` setup word; other setups set `tf_dev_ghost_probe 0`.
Live scenarios: SF bot alone (no cue) probes within the gap; evidence-near halves the gap; probe never through a teammate, never below a third of the magazine, never frozen round; probe hit -> attack + team cue; guess points differ burst to burst inside the radius; walking ghost in sight -> glimpse cue, no lock; running ghost -> focused fight.
Build: `scripts\build-game.bat x64 test` and real build; real-build smoke via `scripts\smoke-map.bat`.

## Existing tests touched
None changed. The P15cf.9 live scenarios get probing off through the setup (above); the human has accepted this with the defaults.

## Evidence plan
Own worktree and dist (never `dist\x64` or the user's game), `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, no mouse capture / focus steal. `tf_test_ghostsf` lines for every check; natural Ghost matches on cs_italy_cz and de_dust2 (5 rounds each) counting probe / team cue / glimpse / guess lines and focused fights only on running ghosts; screenshots of a probe turn and a guess spray (reveal on); real-build smoke run. Rebase on the newest tf-base tag before tagging; keep the main checkout's `game/primext` core.worktree intact.

## Database / env vars
None / none.

## Result (implemented)
- Fork PR redplane/PrimeXT#389, tag `tf-base-389` (rebased on `tf-base-388`, P15cl.5, before merging; rebuilt and rerun after the rebase).
- Deviations from the design: up to 64 nav nodes (not 24) are scored per probe; the `ghost-probe-end` log is aiconsole (test); the live check `check notice` no longer requires a memory entry (a glimpsed walking ghost is noticed but not remembered), and the P15cf.9 scenario `S2 walk 8 m` expects `check glimpse` instead of `check nocue` (L3.5); other P15cf.9 scenarios unchanged (setup turns probing off unless the word `probe` is given).
- Tests: tf_bot_selftest 1660 passed, 0 failed; `tf_test_ghostsf` new checks all ok; P15cf.9 scenarios cf9a (27 ok) and cf9b (24 ok), P15cl.5 group checks (20 ok) after the rebase; real build smoke `smoke-map.bat de_dust2_cz 45` OK (single-player map; no real-build listen-server run: the real build has no bot commands).
- Evidence: `evidence/summary.txt`, cfgs. Natural 7-minute matches (pre-rebase build): de_dust2_cz 203 probes / 24 glimpse cues / 6 guess bursts, cs_italy_cz 247 / 28 / 9 and 4 team cues, no Host_Error. Screenshots (not committed) in the worktree dist `scrshots` show the bot firing at a probe point and guessing.
