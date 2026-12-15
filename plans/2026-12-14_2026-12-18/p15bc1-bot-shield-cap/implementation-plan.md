# P15bc.1 implementation plan: the number of shield bots follows the team size

Task: `description.txt` (AC1-AC11) + `architecture-design.md` (D1-D9, section 5.3 confirmed 2026-12-15). Goal: `../p15bc-bot-shield-cap-and-roaming/goal.md`.
Plan approval delegated by the human to the main session.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bc1`, branch `features/p15bc1-bot-shield-cap` from `origin/main` (includes PR #267); own `dist` (`scripts\build-engine.bat x64`,
  `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`). Never the user's `dist\x64`; never kill the user's game.
- Fork `redplane/PrimeXT` (submodule `game/primext`): branch `tf/p15bc1-bot-shield-cap` from `tf-base-231`. P15bc.2 runs in parallel and shares `client/tf_bot_selftest.cpp`,
  `TACTICAL_FORCE.md`, `server/bot/tf_bot_manager.cpp` (different places). Before tagging: fetch, rebase onto the newest `tf-base-N`, take the next free number, PR into `master`,
  merge commit, tag. Then the `hl` PR: gitlink bump, this plan with "Implementation result", evidence, `features.md` row F15bc.1 done (CRLF kept). Both PRs merged once tests pass.
- Every run: `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `scripts\run.bat` (1600x900), `TF_EXPECT_KIND=test` for test builds, no mouse capture, no focus steal. Evidence images under about 150 KB.
- Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line. No engine or mainui edit, no `description.txt` edit, no Valve/CS content, no branch deleted.

## 2. Changes (under `game/primext/`)

1. `game_shared/bot/tf_bot_shieldcarry.h`, `.cpp`: design 3.1: `kShieldMaxCount` 4, `kShieldRowCount` 5, `kShieldSmallTeamChance` 0.30, `ShieldCapRow`, `ShieldCapOfRow`, `ShieldRowName`,
   `ShieldCountDraw`, `ShieldCountRedraw`; `ShieldCountRoll` removed; header comment updated.
2. `server/bot/tf_bot_manager.cpp`, `.h`: `g_shieldRow[3]` (-1, reset in `LevelStart`), `ShieldPeopleOf( group )` (D3), `DrawShieldCount` uses people and the table and logs the D9 line,
   `ShieldCountFor` redraws in respawn modes on a row change, a once-per-second check in `Frame` (respawn modes, `ShieldsOn`, groups already drawn), `AssignShieldCarriers` draws with
   `ShieldCountDraw( ShieldPeopleOf( group ), roll )` and its rolls arrays use the new `kShieldMaxCount`. Test-build accessors `ShieldRowOf`, `ShieldPeopleCount`; `tf_dev_bot_shieldcount` accepts -1 or 0..4.
   The manager also records, for the test stages, the living carriers found by the last lowering redraw (`kept`).
3. `server/bot/tf_bot_shieldcarry_test.cpp` (test build): `count`, `rounds start|check` changed as in 5.2 of the design; new `redraw <group> <n>` / `redrawcheck <group>`; `TF_Bot_ShieldCarryNoteRound` records people, row, count (5 x 5 table).
4. `client/tf_bot_selftest.cpp`: new `TestBotShieldCapRows`, `TestBotShieldRedraw`; `TestBotShieldCount` rewritten (5.3, confirmed); `TestBotShieldSpawnRule`, `TestBotShieldPickup`, `TestBotShieldPick` extended
   (existing cases unchanged); new tests called right after `TestBotShieldRoles`.
5. `TACTICAL_FORCE.md`: "Bot shield carriers (P15bb.6)" section and the P15ba.6 paragraph, design 3.4.

Not changed: no weapon (no FGD, loadout, back, ground, ballistics, as_ ban row), no `tf_version.h`, no DB diagram, no environment variable, no real-game cvar, no CMake (sources globbed), no `description.txt`.

## 3. Test cases

Self-tests exactly as design 5.1: `TestBotShieldCapRows` (every boundary 3/4, 8/9, 16/17, 24/25 both sides, negative, names, clamped cap), rewritten `TestBotShieldCount` (row 0 at 0, 0.2999, 0.30, 0.9999 and
300 +-1 of 1000 rolls; rows 1-4 uniform over 1000 rolls within +-1, never above cap; team of 4 never above 1; NaN, -1 -> 0; 1.0, 7.0 -> top; `ShieldCountPerRound` as before), `TestBotShieldRedraw`,
and the extended spawn-rule, pickup and pick tests. Every branch of the new pure functions is hit.

Server stages (`tf_test_botshieldcarry`): `count`, `rounds`, `redraw`/`redrawcheck`, plus the unchanged `spawn`, `pickup`, `push`, `faceoff`, `watch`, `holders`, `banned`, `melee`, `reset` re-run as regression.

Existing tests touched: only `TestBotShieldCount` and the `count` / `rounds check` stages, as confirmed in 5.3. No other test edited.

## 4. Evidence and verification

Design 5.4 items 1-8, in the worktree dist. Extracts and small images go to `plans/.../p15bc1-bot-shield-cap/evidence/`; full logs stay in the worktree `.tools/evidence-logs`.
The final report lists the stage result per table row (1-3 at 30 %, 4-8, 9-16, 17-24, 25+), the redraw on a team-size change, the as_ and fy_/aim_ rules unchanged, and the real-build smoke.

## 5. Deviations from the design

None planned. Two interpretation notes:
- Rows 17-24 and 25+ need 17 / 25 people; the live runs use `+maxplayers 32` with bots to reach them (design 5.4 only lists the 4-8 and 9-16 rows live); the 1-3 row is also run live (a 3-person team, several rounds, both outcomes).
- The `kept` figure for the respawn-mode `count` stage is a manager field written by the redraw; nothing in the real game reads it beyond the log.

## 6. Implementation result

Fork PR redplane/PrimeXT #233 (merged, tag `tf-base-232`, on top of tf-base-231; no other tag appeared before tagging, P15bc.2 had not merged). hl PR: this branch `features/p15bc1-bot-shield-cap` (gitlink bump, this plan, evidence, `features.md` row F15bc.1 done). Evidence in `evidence/` (extracts of the engine logs; full logs stay in the worktree `.tools/evidence-logs`).

**Built as planned** (section 2): the pure table and draw, the server people count and redraw (once-per-second check in `Frame`), the changed `count` / `rounds` stages, the new `redraw` / `redrawcheck` stages, `TACTICAL_FORCE.md`. No weapon, FGD, version, cvar or DB change.

**Deviations:** none from the design. Details of the build:
1. The `redraw` stage also sets `tf_bot_quota` to the bot count after its adds or kicks (the manager's quota step otherwise kicks the surplus bots again within a second; found in the first tdm run).
2. `rounds check` no longer demands carrier changes between rounds (a count of 0 or 1 can legally leave them unchanged); it prints them.
3. A round mode's first draw happens at map start with 1 person (only the host is in), as designed (the count is drawn from the people at that moment); the `rounds start` stage counts from the next round.
4. Match limit: the bomb-defuse match is a best of N (`tf_rounds_target`, default 9), so the live round loops set `tf_rounds_target 13` and run 12 restarts (the row 4-8 check needs 12 rounds); the 1-3 row ran twice (2 x 12 rounds).
5. Round mode, 17-24 row: the balanced teams of a 32-slot server stop at 16, so the run uses 17 Rebel bots + host against 3 SF bots (`tf_bot_join_team`). The 25+ row is in free-for-all (25 people). A Rebel-only server ends every round at once (no enemy), so the first attempt (19 Rebel bots, no SF) was discarded.

**Self-tests (test build):** `tf_bot_selftest: 935 passed, 0 failed` (new `TestBotShieldCapRows` 8 checks, `TestBotShieldRedraw` 6, rewritten `TestBotShieldCount` 10, extended spawn / pickup / pick), `tf_weapons_selftest: 1147 passed, 0 failed`, `tf_loadout_selftest: 211 passed, 0 failed`, `tf_vip_selftest: 72 passed, 0 failed`, `tf_mode_selftest: 179 passed, 0 failed`.

**Stages per row of the table** (de_dust2_cz, test build, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture):
- 1-3 people (2 runs x 12 rounds, host + 5 bots, 3 a side; `extract-row-1-3*.txt`): every `count` ok (24 of 24), `rounds` ok, never above 1; counts drawn per group 0 / 1: 11/1 and 10/2, then 4/8 and 8/4 (the 30 % rate is proven by the self-test, the live runs show both outcomes).
- 4-8 people (human's case: host Rebel + 7 bots, 4 a side; 12 rounds, `extract-human-team-of-4.txt`): `people=4 row=4-8` every round, never more than 1 carrier (rounds-carriers-over-count 0), Rebel drew 0 five times and 1 seven times, SF 0 eight times and 1 four times; 12 of 12 `count` ok; `rounds` ok.
- 9-16 people (host + 22 bots, 12 / 11; 10 rounds, `extract-row-9-16.txt`): counts 0..2 (Rebel 3/5/2, SF 3/3/4), 10 of 10 `count` ok, `rounds` ok.
- 17-24 people: round mode 17 Rebel bots + host (18 people) vs 3 SF, 10 rounds (`extract-row-17-24-round.txt`): Rebel counts 0..3 (1/3/5/1), 20 of 20 `count` ok, `rounds` ok; free-for-all 20 bots + host (21 people): count 2, carriers 2, ok (`extract-row-17-24-and-25-ffa.txt`; its second part, the 25+ attempt, stopped at 12 people because the bots join one a second and is superseded by the next line).
- 25+ people: free-for-all 24 bots + host = 25 people (`extract-row-25-ffa.txt`): `row=25+ cap=4 count=2 carriers=2` ok, `holders` 2, `spawn` killed 2 carriers and `spawncheck` ok; the live redraws on the way up (1-3, 4-8, 9-16, 17-24, 25+) are in the log.

**Redraw on a team-size change** (`extract-tdm-redraw.txt`, team deathmatch, 3 Rebel + 3 SF bots + host Rebel): Rebel 4 people row 4-8 count 1 (a carrier spawned); `redraw 1 6` (+6 bots): the log shows `people=9 row=9-16 count=0 scope=redraw` and `redrawcheck` ok (row 1 -> 2, the carrier kept: `stripped-carriers=0 kept=1`, `count` ok with 1 carrier above the count 0, nobody stripped, no new carrier); `redraw 1 -6` (-6 bots): `people=4 row=4-8 count=0 scope=redraw`, `redrawcheck` ok (row 2 -> 1); `spawn` / `spawncheck` ok for both teams. In free-for-all the same redraw shows on every bot join (`people=2 -> 4 -> 9 -> 17 -> 25`).

**as_ and fy_ / aim_ unchanged:** as_oilrig 2 rounds: `shield-skip why=vip-round`, `holders` 1 (the VIP), `banned` ok (`extract-as-oilrig.txt`); fy_dust_c11: `shield-skip why=melee-only`, `melee` ok, 0 holders (`extract-fy-melee.txt`).

**No regression:** a 5-round default-settings match on de_dust2_cz (10 bots; `extract-match.txt`) plays rounds with plants, defuses and explosions (`TFBOMB planted`, `target-bombed` / `target-saved`), no `Host_Error`.

**Real-build smoke** (`scripts\build-game.bat x64`, `TFBUILD kind=game`; `extract-real-build-smoke.txt`): MP de_dust2_cz 3 rounds (`shield-count ... people=5 row=4-8`, carriers 1/1), team deathmatch with 8 bots about 10 minutes (`scope=map`, `scope=redraw`, spawn carriers 1/1), SP fy_dust_c11 loads; no `Host_Error`.
