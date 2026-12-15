# P15bc.2 implementation plan: bots roam the map in team deathmatch, free-for-all and classic

Task: `description.txt` (AC1-AC9) + `architecture-design.md` (D1-D10, approved). Context: `../p15bc-bot-shield-cap-and-roaming/goal.md`. Plan approval is delegated by the human to the main session.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bc2`, branch `features/p15bc2-bot-deathmatch-roaming` from `origin/main` (62f5318); own `dist` (`scripts\build-engine.bat x64`,
  `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`). Never the user's `dist\x64` or game. `TF_LOADOUT_DIR=<worktree>\.tools\loadout`; runs never capture the mouse or take focus.
- Fork `redplane/PrimeXT`: branch `tf/p15bc2-bot-deathmatch-roaming` from `tf-base-231`. Before tagging: fetch, rebase onto the newest `tf-base-N` (P15bc.1 shares
  `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`, `server/bot/tf_bot_manager.cpp`), rebuild, rerun the self-tests, take the next free tag. PR into `master`, merge, tag.
- `hl` PR: gitlink bump, this plan with "Implementation result", evidence (images under about 150 KB), `features.md` row F15bc.2 marked done (CRLF kept). Merge both once tests pass. No branch deletion.

## 2. Changes (exact paths under `game/primext/`)

New:
- `game_shared/bot/tf_bot_roam.h`, `tf_bot_roam.cpp`: `kRoamSpreadDist`, `RoamsFreely`, `NewsStartsHunt`, `HuntFollows`, `RoamPickInfo`, `PickRoamNodeSpread` (D1, D2, D4; 6 passes in the D4 order, personality weights copied from `PickRoamNode`, same roll clamp).
- `server/bot/tf_bot_roam_run.h`, `tf_bot_roam_run.cpp`: `Active()` (mode + test-build `tf_dev_bot_roam_legacy`), `TakenFor()` (D5), `RegisterCvars()`.
- `server/bot/tf_bot_roam_test.cpp` (`#ifdef TF_DEV_TESTS`): `tf_test_botroam start|stop [name]|check <file>|snap`, the 1 s tracker, counters and hooks (5.2 of the design).

Changed:
- `game_shared/bot/tf_bot_goals.h`: `RoamCandidate` gains trailing `Vec3 pos = {}`.
- `game_shared/bot/tf_bot_knowledge.h/.cpp`: `Best( now, includeServer )` overload; `Best( now )` calls it with true.
- `server/bot/tf_bot.h/.cpp`: `RoamGoal()`; `PickGoal` uses the spread pick in roam modes (else `PickRoamNode` as today); D10 `TFBOT roam` log line (test build, `tf_bot_debug >= 1`).
- `server/bot/tf_bot_nav.cpp`: `Gather` fills `pos`.
- `server/bot/tf_bot_brain.cpp`: news-hunt (l. ~285) uses `Best( now, !roam )` + `NewsStartsHunt`; `HuntStep` (l. ~745) uses `HuntFollows`; `CoverStep` uses `Best( now, !roam )`. `roam` false = byte-identical logic to today.
- `server/bot/tf_bot_manager.cpp`: `tf_bot_roam_server::RegisterCvars()`, test command registration, `TF_Bot_RoamTestFrame` next to `TF_Bot_SpacingStatsFrame` (l. ~1150).
- `client/tf_bot_selftest.cpp`: three new tests, runner lines right after `TestBotGoalsRoam`.
- `TACTICAL_FORCE.md`: new section after "Bots keep apart (P15bb.5)"; one sentence each in the P15bb.6 D6 line and the P15o Server-source text (3.4 of the design).

No CMake, asset, FGD, weapon-data, version or database change; no real-game cvar; no new environment variable (test cvar `tf_dev_bot_roam_legacy` only). Re-run CMake configure so the new files are globbed.

## 3. Test cases

Self-tests (`client/tf_bot_selftest.cpp`, test build), exactly as in design 5.1:
- `TestBotRoamModes`: six modes, 3 true / 3 false.
- `TestBotRoamNews`: `NewsStartsHunt` over every (src, roleNone, roam) combination; `HuntFollows` over src x roam; `Memory::Best( now, false )` (Heard beats newer Server; only Server -> null; fresh Seen wins; `Best( now )` unchanged).
- `TestBotRoamSpread`: no-taken equals `PickRoamNode` (100 rolls x 3 personalities); minimum distance 512; spread 768 with pass 1 and `nearestTaken`; passes 2..6 one case each in order; small map; only current -> -1; null/0 -> -1; NaN/out-of-range roll clamp; determinism.
- Existing tests untouched and passing (goals roam, memory, spacing, cover, shield carrier).

Server evidence, design 5.4 (test build, TF_EXPECT_KIND=test): TDM and FFA baseline (`tf_dev_bot_roam_legacy 1`) vs roam, 2 matches x 8 min each (a third per configuration only if a criterion misses narrowly), difficulty 1 and 3 sets as the design says (see deviation 1); classic 5 min; live behaviour checks (snap screenshot, shield carrier + P15bb.7 follower, P15bb.2 hit answer, P15bb.5 spacing lines); bomb defuse 5 rounds and as_oilrig 2 rounds unchanged; no-waypoint map; real-build smoke.

## 4. Existing tests touched
None.

## 5. Database / environment
No schema change, no diagram change, no new environment variable.

## 6. Notes and deviations from the design (to confirm while implementing)
1. Time budget: the design's matrix (2 modes x 2 configs x 2 matches x 8 min, plus a second difficulty set) is about 1.5 h of game time. I will run difficulty 1 for all metric matches and
   a single 8-minute difficulty-3 roam match per mode as a sanity check, unless you want the full second set. Thresholds are used exactly as the design fixes them.
2. The stop rule: if `kpm` is below half the baseline, or any criterion still fails after the third match, I stop and report the numbers without tuning.
3. Line numbers in the design are from tf-base-231 and will be re-read in the code; no behavioural deviation expected.

## Implementation result (STOP RULE FIRED: not merged, not tagged)

**Built as planned:** the pure files `tf_bot_roam.{h,cpp}`, `Memory::Best( now, includeServer )`, `RoamCandidate::pos`, `tf_bot_roam_run.{h,cpp}`, `tf_bot_roam_test.cpp`, the brain/PickGoal/nav/manager wiring, three self-tests, `TACTICAL_FORCE.md`. Fork branch `tf/p15bc2-bot-deathmatch-roaming` (rebased onto tf-base-232, pushed; no tag taken).

**Self-tests:** `tf_bot_selftest: 955 passed, 0 failed` (928 before the rebase = 908 + 20 new; 955 with P15bc.1's 27). No existing test changed.

**Evidence (de_dust2_cz, test build, difficulty 1, 3 matches of 8 min per configuration, baseline = `tf_dev_bot_roam_legacy 1`; `evidence/summary-by-match.txt`):**

| metric (3-match average) | TDM base | TDM roam | FFA base | FFA roam |
|---|---|---|---|---|
| server-hunts / follows | 276 / 109489 | 0 / 0 (ok) | 229 / 20757 | 0 / 0 (ok) |
| cells | 79.7 | 155.3 (1.95x, ok) | 101.3 | 120.7 (1.19x, ok) |
| cells-per-bot-min (need 1.3x) | 20.67 | 19.21 (0.93x, FAIL) | 17.59 | 16.53 (0.94x, FAIL) |
| contact-cells (need 1.3x) | 14.7 | 37.0 (2.5x, ok) | 20.7 | 24.0 (1.16x, FAIL) |
| contact-on-path | 96.9 % | 61.4 % (ok) | n/a | n/a |
| kpm (need 0.5x) | 15.0 | 9.5 (0.63x, ok) | 33.0 | 29.0 (0.88x, ok) |
| spread-ok (need 70 %) | 91 % (base) | 100 % (ok) | 83 % | 100 % (ok) |
| stuck per 100 bot-min (base + 1) | 0 | 22.3 (FAIL) | 0 | 0.8 (ok) |
| ping-pong of picks (5 %) | 2.3 % | 1.8 % (ok) | 0.5 % | 1.2 % (ok) |

Difficulty 3 roam (1 match each): TDM cells 167, kpm 10.4, stuck 4.1; FFA cells 142, kpm 28.2, stuck 0. Classic: the match ends in `Host_Error: SV_AllocEdict: no free edicts (max is 2048)` (dropped weapons accumulate with no round cleanup); the legacy classic baseline run was queued to show whether this predates the change (see the final report).

**Failed criteria after the third match:** cells-per-bot-min in both modes (the baseline hunters run straight lines so they cross as many cells per minute as roaming bots, which pause on arrival: the 1.3x is structurally out of reach), TDM stuck, FFA contact-cells. Not tuned (design stop rule): the human decides.

**Not run (stopped first):** the mission-mode checks, the no-waypoint map, the real-build smoke, the live screenshots.
