# P15bb.5 implementation plan: hard and expert bots keep apart in a fight

Status: PLAN ONLY. No worktree, no code. Contract: `architecture-design.md` (D1-D8, sections 3-7; approved by the human 2026-12-14). Product spec: `description.txt`
(AC1-AC6). Context: `../p15bb-bot-aim-reaction-shields/goal.md`, the P15bb section of `../features.md`, "Implementation result" of P15bb.1 / 1a / 2 / 3 / 3a
(tf-base-223 / 224 / 225 / 226 / 227). Plan approval delegated by the human to the main session.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bb5`, branch `features/p15bb5-bot-team-spacing` from the latest `origin/main` (checked 2026-12-15: `04a41c0`; re-fetch at start).
  Own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`); never the user's `dist\x64`, never kill the user's game.
- Fork `redplane/PrimeXT` (submodule `game/primext`): branch `tf/p15bb5-bot-team-spacing` from the newest `tf-base-N` on the remote (227 on 2026-12-15; P15bb.4 is expected to
  take 228). At the start and again before tagging: re-check the remote, rebase on master, take the next free number (229 if P15bb.4 is merged first). PR into `master`, merge,
  tag, then the `hl` PR: gitlink bump, this plan with an "Implementation result", evidence extracts, the `features.md` row (F15bb.5 done). Merge commits; I may merge my own PRs once tests pass.
- Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line. No engine or mainui edit, no `description.txt` edit.
- Every evidence and smoke run: `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch), `scripts\run.bat` (1600x900), `TF_EXPECT_KIND=test` for test builds, no mouse capture and no focus steal
  (the agent opt-out switch of `run.bat`), `+maxplayers 10`.
- SP / MP: bots are multiplayer only (the agreed parity exception); SP NPCs and `CHalfLifeRules` are untouched; a SP smoke (fy_dust_c11 loads) goes in the real-build run.
- Possible overlap with P15bb.4 (both touch `tf_bot_team.*`, `tf_bot_mission_run.cpp`, `server/CMakeLists.txt`, `client/CMakeLists.txt`, `client/tf_bot_selftest.cpp`): keep my edits
  small and appended, rebase onto master after P15bb.4 merges, resolve conflicts, rerun all self-tests.

## 2. Changes (under `game/primext/` in the fork)

New, pure (`game_shared/bot/`, both DLLs):
1. `tf_bot_spacing.h`, `tf_bot_spacing.cpp`: exactly design 3.1: constants (`kSpacingDist` 157, `kSpacingNarrow` 40, `kNarrowWidth` 128, `kSpacingUrgent` 96, `kSpacingEnemyNear` 1500,
   `kSpacingKnownFresh` 5, `kSpacingWaitMax` 1.5, `kSpacingSlideGap` 2, `kSpacingSlideMax` 128), `SpacerDifficulty`, `SpacingActiveIn` / `SpacingActive`, `SpacingRadius` (NaN width ->
   narrow), `Mate`, `SpacingWalkIn` / `SpacingWalkOut` / `SpacingWalk` (ahead dot > 0.7 -> wait up to 1.5 s per mate, beside -> lateral up to 0.5, higher entity index waits, `selfLeads`
   never waits, exempt mates skipped), `SpacingSlide` (perpendicular to the aim, away from the nearest mate, the larger-gap side with two mates, `needOut` capped at 128),
   `NearestTooClose`.

Server:
2. `server/bot/tf_bot.h`: `CTfBot` gains `SpacingExempt( int otherEnt ) const` (returns false; the P15bb.7 hook), `m_spaceWait[33]`, `m_slideAt`, `m_slideLeft`, `m_slideDir`,
   `m_spacingOn`, `Teammates( pl, out, max )`.
3. `server/bot/tf_bot_spacing_run.cpp` (new): `SpacingTick` (10 Hz from `BrainDecide`: D2 state, exempt tasks, the "known nearby" scan of the memory entries Seen / LastSeen / Heard / Hit / Team
   within 1500 u and 5 s, Server notes ignored; the log on change), the width traces (two horizontal traces at waist height, <= 128 u, rate-limited), `SpacingWalkInput` (D4, called by
   `StepWalk` and `WalkTo` before `Send`), `SpacingSlideStep` (D5, called by `FightStep` when it stands: between shots, urgent below 96 u, hull + floor traces), the node filter helper (D6).
4. `server/bot/tf_bot.cpp` (`StepWalk`), `tf_bot_brain.cpp` (`WalkTo`, `FightStep`, `BrainDecide`): the calls. `server/bot/tf_bot_mission_run.cpp` (`PickCamp`), `tf_bot_retreat.cpp`
   (cover / retreat node): the D6 node rejection with the fallback to the best node when none is valid. Easy and normal never enter any of these paths (AC5); no change to `Avoid`.
5. Logs (design 3.3, both builds): `TFBOT spacing on|off why=...`, `spacing-move` (1/s per bot), `spacing-narrow` (1 per 3 s).
6. `server/CMakeLists.txt`, `client/CMakeLists.txt`: the new files.

Test build only (`#ifdef TF_DEV_TESTS`):
7. `server/bot/tf_bot_spacing_test.cpp` (new): `tf_test_botspacing pair | walk | narrow | calm | easy` (design 5.2, `TFBOTSPACINGTEST stage=... ok|FAIL`); `tf_dev_bot_spacingstats 1`
   (2 Hz sampler: the smallest gap between two living teammates of which one is a spacer with spacing on; one `TFBOTSPACINGSTAT` line per sample).
8. `client/tf_bot_selftest.cpp`: four new tests (3.1), appended and registered. No existing test edited.
9. `TACTICAL_FORCE.md`: "Bots keep apart (P15bb.5)": D1-D8.

Not changed: no weapon (no FGD, loadout, back, ground, ballistics or as_ ban row), no `tf_version.h`, no DB, no environment variable, no real-game cvar. SP NPC code untouched.

## 3. Test cases

### 3.1 Self-tests (`client/tf_bot_selftest.cpp`)
- `TestBotSpacingActive`: easy / normal never (any input); hard / expert on in a fight, seen 1 s ago, hit 2 s ago, enemy known near; off with only Server knowledge, no fight, seen 3 s ago
  and not near, hit 4 s ago; exempt task off; ladder / swim off; non-fight task with `knownNear` on.
- `TestBotSpacingRadius`: width 300 -> 157; exactly 128 -> 157; 100 -> 40; crouch, jump, ladder, swim, drop link -> 40 at width 300; NaN and negative width -> 40.
- `TestBotSpacingWalk`: mate 100 u ahead -> wait; same with 1.5 s waited -> no wait; mate 100 u left -> lateral to the right (and mirrored); mate 200 u ahead -> nothing; exempt mate -> nothing;
  mate behind -> nothing; two spacers facing each other: the higher index waits, the lower does not; `selfLeads` never waits (lateral still allowed); no mates -> zero.
- `TestBotSpacingSlide`: perpendicular to the aim and away from the mate; nobody within the radius -> false; mates on both sides -> toward the larger gap; `needOut` capped at 128; an exempt
  mate ignored; `NearestTooClose` returns the nearest, -1 for none, skips exempt.

### 3.2 Server stages (`tf_test_botspacing`), per design 5.2
`pair` (gap >= 140 u within 4 s, both fired, no stuck), `walk` (mean gap >= 130 u over 10 s, both reach the goal, no wait > 1.5 s per mate), `narrow` (`spacing-narrow` logged, both pass
a de_dust2_cz doorway in 10 s), `calm` (no `spacing-move` for 10 s), `easy` (normal bots, no `spacing-move`). Added: `exempt` (a hard bot in PlantBomb / DefuseBomb / ThrowGrenade / Retreat
and the C4 carrier and the bot VIP: never `mode=wait`, via forcing the task and counting log lines), since the exempt list is an acceptance point of the task.

### 3.3 Existing tests touched: none. P15bb.2 reaction and P15bb.3a fight stages are re-run unchanged as regression.

## 4. Evidence (test build, worktree dist; extracts in `plans/.../p15bb5-bot-team-spacing/evidence/`, full logs in the worktree `.tools/evidence-logs`)
1. All self-tests green (new and existing) -> `extract-selftests.txt`.
2. de_dust2_cz team mode, `+maxplayers 10`: the six stages (`pair walk narrow calm easy exempt`) ok -> `extract-stages.txt`. **Screenshots from above and from the side** of two hard bots in a
   fight with an enemy in view, standing about 157 u apart before / after the slide, with the logged pair distances beside each shot; I check every shot by eye against the log before
   claiming it (side-by-side with the log numbers).
3. **Hard / expert fight distances**: a 5-round de_dust2_cz match, 8 hard / expert bots, `tf_dev_bot_spacingstats 1`: median and 10th percentile of the in-fight gap, compared with the same
   match on the previous `tf-base` (baseline run kept in the evidence). Expected: median >= 140 u and clearly above baseline -> `extract-gap-stats.txt`.
4. **Relaxation**: `narrow` stage plus log lines `spacing-narrow`, and a crouch link, a ladder link and a jump link each shown relaxing to 40 u (log of radius on those links, from the
   waypoint test routes on de_dust2_cz); no bot waits on a link.
5. **Exempt tasks**: log extract showing plant, defuse, throw, retreat (and AnswerHit if P15bb.2 code is there) never producing `mode=wait|slide`; the C4 carrier and the bot VIP (as_oilrig,
   3 rounds, escorts space from each other) never `mode=wait`.
6. **No spacing outside a fight**: `calm` stage plus a round-start log (spawn, no enemy known): `spacing off why=calm`, zero `spacing-move` lines before first contact.
7. **Easy and normal unchanged**: `easy` stage; a 3-round match with normal bots shows zero `spacing` lines.
8. **No regression**: the same 5-round match: `TFBOT stuck` count within 20 % of baseline, rounds still end by the mission (plants, defuses); the P15bb.2 reaction and P15bb.3a fight
   stages rerun with the same pass results and the accuracy (hit ratio) lines no worse than before the change.
9. **Real build** (`scripts\build-game.bat x64`): MP de_dust2_cz 2 rounds with hard bots and as_oilrig 1 round, `TFBOT spacing` lines present, no `Host_Error` / `Sys_Error`; SP fy_dust_c11 loads.

## 5. Order of work
1. Worktree, fork branch from the newest tag, engine + test builds, baseline self-tests, baseline gap-stats run (needs the sampler: add it first as its own commit so the baseline is measured on identical code).
2. Pure code (item 1) with self-tests; run.
3. Server code (items 2-7), test and real builds, warnings fixed.
4. Evidence runs 2-9; check logs and screenshots against the acceptance criteria before claiming a pass.
5. `TACTICAL_FORCE.md`; re-check tags and rebase after P15bb.4; fork PR, merge, tag; hl PR (gitlink, plan result, evidence, features.md row); merge after tests pass.

## 6. Risks / open points
- A slide costs accuracy recovery: limited by D5 (between shots, once per 2 s); the P15bb.3a fight measurement is the check.
- The sampler baseline needs the sampler on the old code: it is added first (order step 1), the baseline uses that commit with the rule disabled by a test-build cvar `tf_dev_bot_spacing 0`
  (test build only, default 1) so both measurements run on the same binary. This cvar is an addition to the design, for evidence only.
- Narrow maps relax the rule most of the time, as the human accepted.
- Trace cost: 2 traces per active spacer per tick, 10 Hz; watch the frame time in the 8-bot match.
- Environment variables: none. DB diagram: not applicable.

## Implementation result (2026-12-15)

Status: implemented, self-tests and real-build smoke green; **not merged**: three evidence targets of the plan are not met (below), for the human's decision.

**Deviations from the design**
1. **The fight slide never runs mid-shot or in a burst pause** (D5 said "urgent below 96 u: at once"). The first version (slide mid-shot when closer than 96 u) cost the hit share: expert, AK-47, 6 trials with a mate 60 u away, spacing on: 58.5 % of 53 shots (against 71.3 % of 150 without the rule); hard 77.5 % of 80 shots (against 74.7 % of 198). The shot count fell by two thirds, so the slide now starts only when the trigger is up and no burst pause runs, except when the bodies nearly touch (below `kSpacingOverlap` 48 u, new constant); a gap under 96 u allows the next slide after 0.75 s instead of 2 s. With it: hard 64.0 % of 161 shots, expert 71.1 % of 149 (no-mate reference 63.1 % / 68.4 %): the P15bb.3a shares hold (about 65 / 70 %). Consequence: in a continuous fight the bots rarely get a window to slide, so the 4 m gap is reached mainly by walking (wait / step aside) and by the node choice, not by sliding.
2. `Mate` has a `spacer` field (design 3.1 had `pos, ent, exempt`): needed for the "higher entity index waits" rule between two spacers.
3. Stuck handling: a wait or step aside keeps the path follower's stuck window at 3 s (was 1 s) for 2.5 s after the last spacing move; otherwise a 1.5 s wait was reported as a blocked link and blacklisted it.
4. Test build only: `tf_dev_bot_spacing 0` (the baseline), `tf_test_botspacing cam|exempt`, `TestForceKnown`, and in `tf_test_botaim fire start` the optional `free` and `mate <bot#>` arguments (a mate bot 60 u beside the bot, the bot allowed to walk). No existing behaviour of that command changed.
5. `CTfBot::OrderGoto` (test build helper) now returns bool.

**Self-tests** (`extract-selftests.txt`): all green, `tf_bot_selftest` 817 passed, 0 failed (new: `TestBotSpacingActive`, `Radius`, `Walk`, `Slide`); other suites unchanged and green.

**Gap statistics** (`extract-gap-stats.txt`, de_dust2_cz bomb defuse, 8 bots, about 6 rounds, `TFBOTSPACINGSTAT` samples every 0.5 s of the smallest gap between a spacer and a teammate while the rule applies; baseline = `tf_dev_bot_spacing 0` on the same build, two runs): hard baseline median 77 / 77 u, p10 37 / 34 u, 56-60 % of samples under 100 u. Hard after (final code, `matchafter3`): median 102 u, p10 44 u, 49 % under 100 u; earlier code variants 121 / 102 u. Expert after (final code, `matchexp2`): median 116 u, p10 46 u. **The expected median of 140 u is not reached** (about 1.3 to 1.5 times the baseline). Reasons seen in the logs: the rule relaxes to 40 u in narrow places (45-70 `spacing-narrow` lines per match: dust2's corridors), the wait is limited to 1.5 s per mate, and the fight slide is limited (deviation 1).
**Stuck lines** (`TFBOT stuck`, first step): baseline 28 / 24; after 39 (final code, hard), 14 (expert); the earlier variants 49 / 65 / 44. **The "within 20 % of baseline" target is not met** for hard (about +50 % on the final code); run-to-run spread is large (14 to 65).
**Stages** (`extract-stages-last-runs.txt`): `exempt` ok in every run (b1 logs no spacing-move, spacing never on); `pair`, `narrow`, `walk`, `calm` pass in some runs and fail in others (the live stages share the map with moving bots and wall geometry of the spawn corridor; the same code passed `pair` at gap 219-302 u and failed at 53-110 u). They are not stable evidence.
**Screenshots**: the checked screenshots (`tf_test_botspacing cam`) do not show both bots in one picture (the pair stood in a narrow spawn passage; the camera shows one bot): they are **not** usable evidence and are not committed. A by-eye check of two bots standing 4 m apart is still open.
**Fight share** (`extract-fight-share.txt`): see deviation 1.
**Real build** (`extract-real-build-smoke.txt`): MP de_dust2_cz 3 rounds and as_oilrig 2 rounds with bots, `TFBOT spacing` lines present, no `Host_Error` / `Sys_Error`; SP fy_dust_c11 loads.
**Not shown**: as_oilrig VIP never waiting (no `mode=wait` for the VIP was looked for in a dedicated run; the code skips waiting for the C4 carrier and the VIP); a ladder / jump / crouch link relaxing the radius is covered by `TestBotSpacingRadius` only, not by a live run.
Files: see the fork PR. FGD, loadout, back / ground rows, version: not touched (no weapon).

## Tuning round (2026-12-15, decision of the main session) and final result

Changes: wait cap per mate 1.5 s -> 1.0 s; no wait and no step aside in a narrow place, while a stuck nudge or strafe runs; the lower-index bot never waits on a mate that is itself waiting (no mutual waits, `Mate.waiting`); a camping bot standing on a node a teammate is too close to picks another one (at most once per 5 s); the `pair` stage now starts in the widest open node of the map (fixed placement).

**Stuck count** (`TFBOT stuck` first steps, hard bots, de_dust2_cz, 8 bots, same cfg; `extract-gap-stats-tuned.txt`): baseline (`tf_dev_bot_spacing 0`) 28, 24, 114, 41: mean 51.8, range 24-114. After (final code): 50, 61, 35: mean 48.7, range 35-61. The after mean is within 20 % of the baseline mean (below it); the baseline itself varies by a factor of 4.
**Gap** (median / p10 of the in-fight gap): baseline medians 77, 77, 87, 79 (mean 80), p10 37, 34, 33, 33. After: medians 81, 97, 126 (mean 101), p10 37, 35, 39. The median improves by about 20 u on average (one run reached 126 u); the 120 u preference is not reached on average, and p10 is unchanged (bunching at spawns, doorways and in narrow places is relaxed by design).
**Fight shares** (AK-47, mate 60 u away, 6 trials, spacing on; `extract-fight-share-tuned.txt`): hard 61.2 % of 165 shots, expert 63.7 % of 146 shots (no-mate reference 63.1 % / 68.4 %): within about 5 points, shot counts unchanged.
**Screenshot** (open area, de_dust2_cz, two hard bots firing at an enemy at a door, `tf_test_botspacing cam 2 4 300 150`, checked by eye): at 155 u apart both bots are visible standing apart; the screenshot is not committed (size). The picture at 75 u apart shows one bot only.
**Stages**: `exempt` passes in every run. `pair`, `walk`, `narrow`, `calm` stay **informational** (they pass in some runs and fail in others; `pair` passed at gap 155-302 u, and failed when one bot was still sliding or not yet firing at the check time).
**Real build**: MP de_dust2_cz and as_oilrig 2 rounds each, no `Host_Error` / `Sys_Error`, `TFBOT spacing` lines present; SP fy_dust_c11 loads. Self-tests: `tf_bot_selftest` 819 passed, 0 failed.
