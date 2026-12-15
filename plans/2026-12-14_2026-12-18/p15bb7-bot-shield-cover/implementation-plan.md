# P15bb.7 implementation plan: a teammate bot follows the shield holder

Task: `description.txt` (AC1-AC5) + `architecture-design.md` (D1-D9, approved by the human 2026-12-14; an escort may follow the VIP's shield on as_ maps).
Context: `../p15bb-bot-aim-reaction-shields/goal.md` (Q14, Q20, Q22), the P15bb section of `../features.md`, P15bb.1 / 1a / 2 / 3 / 3a / 4 / 6 plans (tf-base-223 to 229; .6 took 229)
and P15bb.5 (branch `tf/p15bb5-bot-team-spacing`, expected `tf-base-230`). The `SpacingExempt( int otherEnt ) const` hook is in `server/bot/tf_bot.h` l. 132 (returns false) and is used
by `tf_bot_spacing_run.cpp` l. 54 (`out[n].exempt = SpacingExempt( i )`); the pure spacing functions already skip exempt mates. Plan approval delegated by the human to the main session.
Note: the P15bb.5 and .6 plan files in the main checkout have no "Implementation result" section yet, so the merged behaviour was read from their plans, designs and the .5 branch code.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bb7`, branch `features/p15bb7-bot-shield-cover` from the latest `origin/main` at start; own `dist` (`scripts\build-engine.bat x64`,
  `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`); never the user's `dist\x64`, never kill the user's game.
- Fork `redplane/PrimeXT` (submodule `game/primext`): branch `tf/p15bb7-bot-shield-cover` from the newest `tf-base-N` on the remote at start (229 today; 230 once P15bb.5 is merged).
  If P15bb.5 is not merged at start, branch from `tf/p15bb5-bot-team-spacing` and rebase onto `master` after it merges. Before tagging re-check the remote tags and take the next free
  number (231 if P15bb.5 takes 230). PR into `master`, merge (merge commit), tag, then the `hl` PR: gitlink bump, this plan with an "Implementation result", evidence extracts,
  the `features.md` row (F15bb.7 done). I may merge my own PRs once tests pass.
- Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line. No engine or mainui edit, no `description.txt` edit.
- Every evidence and smoke run: `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch), `scripts\run.bat` (1600x900), `TF_EXPECT_KIND=test` for test builds, the agent opt-out of mouse capture
  and focus steal, `+maxplayers 10`. Evidence JPGs are cropped or downscaled contact sheets, each under about 150 KB.
- SP / MP: bots are multiplayer only (the agreed parity exception); SP NPCs and `CHalfLifeRules` untouched; the real-build run also loads SP fy_dust_c11.

## 2. Changes (under `game/primext/` in the fork)

New, pure (`game_shared/bot/`, both DLLs):
1. `tf_bot_cover.h`, `tf_bot_cover.cpp`: exactly design 3.1: constants, `FollowCand`, `PickFollower` (hard / expert only, alive teammate, not holder / VIP / bomb task / C4 carrier / already
   following, released at least 3 s ago, path <= 1200 u; shortest path, ties lower entity index; -1 none), `FollowActive`, `FollowSlot` (56 u back, 24 u to a side, NaN yaw -> straight behind),
   `FollowEnd` + `FollowCheck` + `FollowEndName`, `ShouldFlipSide` (held >= 0.3 s and >= 1 s since the last flip).
2. `tf_bot_types.h`, `tf_bot_tasks.cpp`: `TaskId::FollowShield` appended before `Count`, `DefaultDesire` 65, log name `follow`.

Server:
3. `server/bot/tf_bot_cover_run.cpp` (new): the team board (`holder -> follower` per team, 2 Hz from the manager), recruit scan (800 u radius, graph path length), `FollowActive` inputs
   (fight near from the memory Seen within 3 s, P15bb.5 "known nearby" rule, holder advancing: bot Move / Hunt task or human speed > 50 u/s with an enemy within 2000 u), `FollowStep`
   (WalkTo slot beyond 128 u, direct inside, still inside 16 u, view on the threat or the holder's facing), slot traces (hull clear, floor within 24 u; other side; behind; loose 96 u),
   the end checks, the logs (design 3.4 incl. `follow-gap` every 2 s).
4. `server/bot/tf_bot.h`: `m_followHolder`, `m_followSide`, `m_followFlipAt`, `m_followReleasedAt`, `m_lineHeldAt`, `FollowingHolder()`, `Follower()`; `SpacingExempt` made real (D8: own
   holder, and for a bot holder his own follower; everyone else false).
5. `server/bot/tf_bot_brain.cpp`: `RunTask` runs `FollowStep`; `FightStep` keeps a follower within 40 u of the slot (walks while aiming, the FlankStep pattern) and, while following, flips the
   side on `ShouldFlipSide` after the teammate-in-line hold instead of the P15bb.1 random side-step. `FriendInLine` unchanged. A mission task above 65 or the C4 releases (D7).
6. `server/bot/tf_bot_manager.cpp`: calls the board update from the StartFrame update; a disconnecting holder or follower is released.
7. `server/CMakeLists.txt`, `client/CMakeLists.txt`: the new files.

Test build only (`#ifdef TF_DEV_TESTS`):
8. `server/bot/tf_bot_cover_test.cpp` (new): `tf_test_botcover bot | human | fire | release | easy | vip | spacing` (design 5.2, `TFBOTCOVERTEST stage=... ok|FAIL`). Stage `human` uses the
   scratch profile and moves the host by teleport along a route; `release` also covers `no-shield` (dropped), and I add `far` (holder teleported beyond 1200 u) and `mission` (follower forced to
   PlantBomb) so all four release cases of the evidence list have a stage.
9. `client/tf_bot_selftest.cpp`: new tests `TestBotFollowPick`, `TestBotFollowActive`, `TestBotFollowSlot`, `TestBotFollowCheck`, `TestBotFollowFlip`, plus a spacing-exempt case (below), appended
   and registered. No existing test edited.
10. `TACTICAL_FORCE.md`: "Shield cover (P15bb.7)": D1-D9.

Not changed: no weapon (no FGD, loadout, back, ground, ballistics or as_ ban row), no `tf_version.h`, no DB, no environment variable, no new real-game cvar (test build may add
`tf_dev_` knobs only if a stage needs one), no description.txt. Database diagram: not applicable.

## 3. Test cases

Self-tests (`client/tf_bot_selftest.cpp`), per design 5.1:
- `TestBotFollowPick`: easy and normal never; hard and expert yes; shortest path wins; ties -> lower index; the VIP, a holder, a bomb-task bot (Plant / Defuse / Escape), a C4 carrier, a bot
  already following, one released 2.9 s ago (3.1 s ago is fine), one at path 1201 u, dead, non-teammate -> never; empty list and all-rejected -> -1.
- `TestBotFollowActive`: each of fightNear / knownNear / holderAdvancing alone -> true; none -> false; holder dead or no shield with every other flag on -> false.
- `TestBotFollowSlot`: 56 u behind along the yaw (yaw 0, 90, 180, negative) and 24 u to side +1 and -1 (mirrored), side 0 -> straight behind, NaN yaw -> straight behind the position, z = holder's.
- `TestBotFollowCheck`: every `FollowEnd` branch (Dead, NoShield, Far at 1200 u boundary, unreachable -> Far, Inactive, Mission, None), priority order, the seven names.
- `TestBotFollowFlip`: held 0.2 s -> no; 0.3 s -> yes; flipped 0.5 s ago -> no; flipped 1.0 s ago -> yes.
- `TestBotSpacingExempt` (new, P15bb.5 untouched): an exempt mate is skipped by `NearestTooClose` and `SpacingWalk`; a non-exempt one still counts. Existing `TestBotSpacing*` pass unchanged.
- Every `if` / `switch` case of `tf_bot_cover.cpp` is hit (coverage by inspection of the cases above).

Server stages (`tf_test_botcover`, test build, each prints `ok` or `FAIL`):
- `bot <holder#> <bot1#> <bot2#> <enemy#>`: exactly one `follow start` names the holder within 2 s, the other bot does not follow (AC2), over 10 s of advance the sampled gap is 40-120 u and
  behind the holder (dot < -0.5) in >= 80 % of samples (AC1).
- `human <bot#> <enemy#>`: the same with the host holding the shield.
- `fire <enemy#>`: the follower fires (`TFBOT fire`), no `friendly-damage` naming the holder, after a `holdfire why=teammate-in-line` a `follow-side` flip within 1 s ("never through him", "switching sides when blocked").
- `release`: holder killed -> `follow end why=dead` and next task a fight or mission within 1 s (AC3); holder drops the shield -> `no-shield`; holder teleported > 1200 u -> `far`; follower forced to
  PlantBomb -> `mission`; the same bot is not re-picked within 3 s.
- `easy`: normal-difficulty teammates only (and an easy one): no `follow start` (AC4).
- `vip`: as_oilrig, bot VIP with shield and two hard escorts: one escort follows, the other escorts normally, the VIP's speed within 10 % of a VIP without escorts.
- `spacing`: during `bot`, no `spacing-move` line names follower and holder as a pair; the second teammate stays >= 140 u from both. Plus a regression stage run: `tf_test_botspacing` stages and the
  P15bb.3a fight-share numbers (burst control) unchanged.

Existing tests touched: none.

## 4. Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`; extracts in `plans/.../p15bb7-bot-shield-cover/evidence/`, full logs in the worktree `.tools/evidence-logs`; screenshots checked by eye before relaying)

1. Self-tests green.
2. de_dust2_cz, `tf_dev_bot_shieldcount 1`, hard / expert bots: `bot` ok; a follower about 56 u behind and 24 u to the side of a bot shield holder, firing past him. Log: `follow start`,
   `follow-gap` samples, `follow-side` flips, `fire` lines. Screenshots: side view and from-above (spectator or high free camera) contact sheets every 0.5 s, checked by eye for "beside and behind,
   never through". `fire`, `easy`, `spacing` ok.
3. Same map, the host with the shield (scratch profile): `human` and `fire` ok; screenshots from the side and above of the bot behind the host firing past him; a blocked case (narrow doorway or
   holder standing in the line) showing the side switch and the held fire.
4. Release cases: `release` ok for holder dead, shield dropped, too far, mission task; each with the `follow end why=...` log line and a screenshot of the follower fighting normally after.
5. as_oilrig: `vip` ok, an escort behind the VIP's shield (screenshots), the other escort not following, the VIP not slowed.
6. Easy / normal never follow (`easy` stage and a 5-minute match log with no `follow start` for them); spacing exemption working (`spacing` stage: no `spacing-move` between the pair, third bot keeps its distance).
7. No regressions: 5-round de_dust2_cz match, 8 hard / expert bots: the P15bb.3a fight shares (burst / fire shares from its evidence log lines) within its reported range, the P15bb.5 stuck counts
   not above its reported figures, `follow start` / `follow end` pairs and follow time per round, no `friendly-damage` line from a follower.
8. Real-build smoke (`scripts\build-game.bat x64`): MP de_dust2_cz with bots, 2 rounds; as_oilrig 1 round; SP fy_dust_c11 loads; no `Host_Error`; `TFBOT follow` lines present in the real build.

## 5. Order of work

Worktree and fork branch -> pure files and self-tests -> brain / manager / `SpacingExempt` wiring -> test build and self-tests -> `tf_test_botcover` stages -> evidence 2-7 ->
`TACTICAL_FORCE.md` -> real build and smoke -> fork PR, merge, re-check tags, tag (next free number) -> `hl` PR with the gitlink, plan result and evidence.

## 6. Risks / open points

- P15bb.5 is in a final tuning round: its `SpacingExempt` signature or `tf_bot_spacing_run.cpp` may change; I rebase after it merges and re-run its self-tests and stages.
- Corridors: both side slots blocked -> the follower holds fire behind the holder (design risk); I report how often in the evidence match.
- The holder's `knownNear` / fight inputs need the P15bb.5 scan helper; if it is private to `tf_bot_spacing_run.cpp` I expose it (a small header move), no behaviour change.
- A human holder is not steered, so a follower may be left behind at speed: it releases at 1200 u (`far`), as designed.

## Implementation result (2026-12-15)

Fork PR redplane/PrimeXT #232 (merged, tag `tf-base-231`, on top of tf-base-230 = P15bb.5). hl PR: this branch `features/p15bb7-bot-shield-cover` (gitlink bump, plan, evidence, `features.md` row). Evidence files in `evidence/`.

**Built as planned** (files of section 2): `tf_bot_cover.{h,cpp}`, `TaskId::FollowShield`, `tf_bot_cover_run.cpp` + `tf_bot_cover_board.h`, `SpacingExempt` filled, `FightStep` / `RunTask` / manager wiring, `tf_bot_cover_test.cpp` (`tf_test_botcover`), `TACTICAL_FORCE.md`, self-tests. No weapon, FGD, DB, env var or cvar change.

**Deviations from the design (all found in the live runs, all in the fork, documented in `TACTICAL_FORCE.md`):**
1. `kFollowSide` 48 u (design 24 u): the `FriendInLine` check shifts its lines 16 u to both sides, so a 24 u side slot never cleared the holder and the follower held fire for ever (fired=0 in three runs). With 48 u the follower fires past him; `follow-side` flips on a held line still exist (0 to 4 per 10 s stage).
2. `kFollowFightTol` 24 u (design 40 u): at 40 u the follower stood beside the holder (gap 40-50) instead of in the slot.
3. Slot validity uses three waist-height lines (12 u apart) instead of a hull trace (the hull trace failed on every slope).
4. A follower never takes the existing "duel that does not end" advance of `FightStep` (it left the holder every 4 s against a target that never dies).
5. "Reachable" for the end check is the same floor (z within 200 u), not a path search (the recruit step does use the path cost, 1200 u). The loose slot is 96 u straight behind the holder, not "along his path".
6. Stats for the evidence (`m_fs`) leave out time in SeekCover / Retreat / ThrowGrenade (a reload behind cover is no slot time).
7. The design's stage names `bot`, `human`, `release`, `vip`, `spacing`, `easy`, `fire` became `auto [easy|human] [tight]` + `mark` / `check <label>` / `fire` / `trigger dead|drop|far|mission` / `releasecheck` / `vip` / `spacing` / `easy` / `cam`; the `spacing` criterion became "the other teammate is at least 140 u from both for 80 % of the samples" (P15bb.5 lets a walking bot pass at less than 140 u).

**Tests.** Self-tests in the test build: `tf_bot_selftest: 908 passed, 0 failed` (new: `TestBotFollowPick`, `TestBotFollowActive`, `TestBotFollowSlot`, `TestBotFollowCheck`, `TestBotFollowFlip`, `TestBotSpacingExempt`; 49 new PASS lines in `extract-selftests.txt`; no existing test edited). x64 test and real builds clean.

**Stages** (`extract-stages.txt`; de_dust2_cz tdm, 8 hard bots, `tf_dev_bot_shieldcount 1`; the holder is a paused bot carrier walked by teleport steps, or the host with the shield; enemy paused, god mode, 800 u ahead; the follower fights him):
- bot holder: `still` 86 samples, 100 % in 40-120 u and behind (in slot 10.0 / 10.0 s); `walk` (holder 96 u/s) 88-90 %; follower fired, fire-through-by-follower 0, other bot never follows.
- human (host) holder: `still` 100 %, `walk` 100 % (85 samples), fired, fire-through 0.
- release: `why=mission` (follower forced to PlantBomb), `why=no-shield` (shield dropped), `why=dead`, `why=far` (holder teleported 1331 u): all four ok.
- easy: normal-difficulty teammates, 20 s: no `follow start` (`easy` ok). as_oilrig `vip`: the bot VIP holds the shield, exactly one escort follows (`holder-kind=vip`), the other does not, VIP maxspeed 117.5 (plain); `walk` 97 %, fired, fire-through 0.
- spacing: the follower reports `exempt-holder=1`, 0 spacing moves; the other teammate stays at 140 u or more from both in 100 % of the samples (final run; 44-55 % in two earlier runs, where it walked past).
- Variance: earlier runs of the same stage varied (20 % to 100 %) until the test map placement (clear line from the holder to the bots) and the follower's duel advance were fixed; the last three runs of `bot` all pass.

**Follower stats, 5-round-style match** (`mp_roundtime 1`, 8 hard bots, de_dust2_cz, about 400 s, same cfg as the P15bb.5 match): 26 `follow start` / 26 `follow end` (ends: 10 reset (round or death), 9 far, 3 inactive, 3 dead, 1 mission); total follow time 586 s, **time in the slot 85 s (14 %)**, side flips 1, both side slots invalid in 199 of 2637 slot evaluations (**7.5 %**), good samples (40-120 u, behind) 1296 / 4615 (28 %). In a real match the holder (a pushing bot carrier) moves faster than the follower can keep the slot, so most follows end `far` (1200 u); the pair rarely stays together. Fire-through: 8 `friendly-damage` lines in the match, one with a follower as attacker and its holder as victim: it is a **flashbang** the follower threw (`kind=flash`, damage blocked by friendly fire off), no bullet; **bullets through the holder: 0**. This is the one honest weak point of the feature: it works as designed when the holder pushes slowly or stops; a holder bot that runs ahead loses its follower.

**Regression** (`extract-regression.txt`): P15bb.3a fight shares with a mate at 60 u (`tf_test_botaim fire ... mate`): hard 65.3 % (baseline about 61 %), expert 71.5 % (baseline about 64 %), bursts of 3 as before. P15bb.5 stuck counts: `TFBOT stuck` 20 in the match (baseline mean about 49, range 35-61). Spacing (`SpacingActive`, `NearestTooClose`) tests unchanged and green.

**Screenshots** (JPG, 4 files under 80 KB, checked by eye): `bot-holder-side-view.jpg` (side view: the shield holder and the follower beside / behind him, tracers past the shield), `vip-escort-behind-and-above.jpg` (as_oilrig: the escort right behind the VIP's shield, from behind and above), `vip-escort-side-view.jpg`, `human-holder-follower-fires-past.jpg` (a view from behind the follower, HUD name of the bot Juliet, after the human run: the follower fires past the shield holder; the holder in this frame is the bot that carried the shield, not the host). The above-view of the de_dust2_cz bot run was not captured in the final code (a teleported player's view pitch stays small); the as_oilrig shot replaces it. There is no screenshot of the host himself as the holder (the host cannot be both the camera and the holder); the human case is shown by the stage numbers and logs only.

**Real-build smoke** (`extract-real-build-smoke.txt`, `scripts\build-game.bat x64`): MP de_dust2_cz 3 rounds with `follow start` lines, as_oilrig 4 rounds with `holder-kind=vip` follows, SP fy_dust_c11 loads (singleplay, classic): no `Host_Error`.
