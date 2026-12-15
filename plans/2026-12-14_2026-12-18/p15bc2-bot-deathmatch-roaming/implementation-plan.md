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

## Implementation result

**Built as planned:** `tf_bot_roam.{h,cpp}`, `Memory::Best( now, includeServer )`, `RoamCandidate::pos`, `tf_bot_roam_run.{h,cpp}`, `tf_bot_roam_test.cpp`, brain / PickGoal / nav / manager wiring, `TACTICAL_FORCE.md`.
**Added by the human's decision 2026-12-15 (after the first evidence round):** a stuck fix. A roam destination is dropped (and avoided for 90 s) after **3 stuck re-plans on the same destination**
(`RoamStuckCount`, `kRoamStuckLimit` 3) or after **8 s within 64 u of one spot while walking it** (`RoamProgress`; 8 s so it fires before the 15 s the tracker calls stuck). Log
`TFBOT roam-abandon slot=<n> goal=<node> why=stuck|no-progress` (test build). Fork PR redplane/PrimeXT#234, tag tf-base-233.

**Self-tests:** `tf_bot_selftest: 964 passed, 0 failed` (955 before the fix + 9: roam stuck count, roam progress, pick after a drop). No existing test changed.

**Evidence, de_dust2_cz, test build, difficulty 1, 8-minute matches, baseline = `tf_dev_bot_roam_legacy 1`** (`evidence/summary-by-match.txt`, `evidence/raw-summaries.txt`):

| 3-match average | TDM base | TDM roam (before fix) | TDM roam (with fix) | FFA base | FFA roam |
|---|---|---|---|---|---|
| server-hunts / follows | 276 / 109489 | 0 / 0 | 0 / 0 | 229 / 20757 | 0 / 0 |
| distinct cells | 79.7 | 155.3 (1.95x) | 152 (1.9x) | 101.3 | 120.7 (1.19x) |
| cells-per-bot-min | 20.67 | 19.21 (0.93x) | 21.6 (1.04x) | 17.59 | 16.53 (0.94x) |
| contact-cells | 14.7 | 37.0 (2.5x) | 35.3 (2.4x) | 20.7 | 24.0 (1.16x) |
| contact-on-path | 96.9 % | 61.4 % | 68.0 % (29 points lower) | n/a | n/a |
| kills per minute | 15.0 | 9.5 (0.63x) | 10.7 (0.71x) | 33.0 | 29.0 (0.88x) |
| spread-ok | 91 % | 100 % | 100 % | 83 % | 100 % |
| stuck per 100 bot-min | 0 | 22.3 (FAIL) | **0, 0, 0 (ok)** | 0 | 0.8 |
| ping-pong | 2.3 % | 1.8 % | ok | 0.5 % | 1.2 % |

Stuck re-measure (TDM roam with the fix, 3 matches): 0 / 0 / 0 stuck, 3 / 2 / 1 abandons: passes (baseline + 1 = 1 per 100 bot-min). Difficulty 3 roam (1 match each, before the fix): TDM cells 167, kpm 10.4; FFA cells 142, kpm 28.2.

**Accepted by the human 2026-12-15:** cells-per-bot-min (1.3x target: 0.93x TDM / 0.94x FFA before the fix, 1.04x TDM after) and the free-for-all contact-cells (1.16x against 1.3x). Recorded in `goal.md`, `features.md` and `architecture-design.md`.

**Other checks (with the fix):**
- P15bb.7 follower (`tf_test_botcover auto`, TDM, 1 shield carrier): `follow2`: follower found, still 100 % good, fire ok, walk 92 % good, 0 flips, exempt-holder ok; the final `spacing` stage FAILs on "second bot at 140 u+" (32 %), and the same stage also fails with `tf_dev_bot_roam_legacy 1` (72 %): the second bot is a free roamer now near the pair (the P15bb.7 evidence had it hunting). The follower-spacing-moves stay 0 (exempt). A first run had a follower flip (6 then 4) and one `fire fired=0`: P15bb.7 follower code is unchanged.
- P15bb.5 spacing: spacing moves (wait / side / slide / narrow) still happen in the roam runs, same code, same counters as the legacy run.
- Mission modes unchanged: de_dust2_cz bomb defuse, 5 rounds: `spread-picks 0`, Server hunts 33 (today's rule), 1 plant, no `Host_Error`; as_oilrig 2+ rounds: `spread-picks 0`, VIP rounds end (`vip-assassination`, `vip-no...`), `TFBOT split skipped why=one-target` as before.
- No-waypoint map (fy_dust_c11, `tf_mode tdm`): `TFBOT nav=none`, bots `task=hold`, no crash.
- Real-build smoke (`TF_EXPECT_KIND=game`): TDM 8 bots 3.3 min (25 kills), FFA 2.5 min (74 kills), bomb defuse 2 rounds ended, SP fy_dust_c11 loads; no `Host_Error`.
- Classic (out of scope, separate task): `Host_Error: SV_AllocEdict: no free edicts (max is 2048)` with roaming AND with the legacy baseline (`tf_dev_bot_roam_legacy 1`): not caused by this task. Dropped weapons pile up as ground entities (about 2200 `TFWPOSE ground` and 1800 pickups in the log, item edicts reach 2047) because classic has no round restart to clear them.
