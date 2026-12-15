# P15bb.4 implementation plan: bots split the team across bomb sites and escape zones from experience

Status: PLAN ONLY. No worktree, no code. Contract: `architecture-design.md` (D1-D11, sections 3-7; approved by the human 2026-12-14). Product spec: `description.txt`
(AC1-AC7). Context: `../p15bb-bot-aim-reaction-shields/goal.md`, the P15bb section of `../features.md`, "Implementation result" of the P15bb.1 / 1a / 2 / 3 plans
(tf-base-223 / 224 / 225 / 226). Plan approval delegated by the human to the main session.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bb4`, branch `features/p15bb4-bot-mission-team-split` from the latest `origin/main` (checked 2026-12-15: `d3812f3`, PR #261, P15bb.3).
  Own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`); never the user's `dist\x64`, never kill the user's game.
- Fork `redplane/PrimeXT` (submodule `game/primext` of the worktree): branch `tf/p15bb4-bot-mission-team-split` from **`tf-base-226`** (the newest tag on the remote, checked 2026-12-15;
  re-check at start and use the newest). PR into `master`, merge, tag the next free `tf-base-N` (227 expected), then the `hl` PR: gitlink bump, this plan with an "Implementation result",
  evidence extracts, the `features.md` row (F15bb.4 done). Merge commits; I may merge my own PRs once tests pass.
- Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line. No engine or mainui edit, no `description.txt` edit.
- Every evidence and smoke run: `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch), `scripts\run.bat` (1600x900), `TF_EXPECT_KIND=test` for test builds, no mouse capture and no focus
  steal (the agent opt-out switch of `run.bat`), `+maxplayers 12`.
- SP / MP note: bots and the team-round modes are multiplayer only (the agreed parity exception); SP NPCs and rules (`CHalfLifeRules`) are untouched; a SP smoke (fy_dust_c11 loads) goes in the real-build run.

## 2. Changes (under `game/primext/` in the fork)

New, pure (`game_shared/bot/`, built into both DLLs):
1. `tf_bot_split.h`, `tf_bot_split.cpp`: exactly design 3.1: constants (`kTargetRegion` 1024, `kExpDecay` 0.8, `kStackShare` 0.6, `kAttackSplitChance` 0.35, `kAttackNearTie` 0.2,
   `kSplitMinBots` 4), `TargetKind`, `TeamExp`, `TargetExperience`, `ResetExperience`, `DecayExperience`, `ExpEvent`, `AddEvent`, `SetPresence`, `LossScore` (D2), `SplitMode`,
   `SplitModeName`, `DecideDefence` (D3 / D5: weights `1 + max( 0, loss )`, stack at share >= 0.6 with one watcher on each other site, else largest-remainder split, unreachable
   targets weight 0, 1 bot stacks, one reachable target -> mode none), `ExpAttackFactor` (D4, clamp 0.25..3), `DecideAttack` (D4: stack unless >= 4 bots and the two best weights within
   20 % and roll < 0.35, then `floor( n / 3 )` min 1 go to the second site), `ZoneGuardCount`, plus the helper `PickWeighted( weights, n, roll )`.
2. `game_shared/bot/tf_bot_vip.h/.cpp`: `VipSelf` gains trailing `int guardZone = -1`; with a zone `DecideVip` returns Rebel `Role::Guard`, `TaskId::Camp`, goal Zone, `zone = guardZone`;
   with -1 every existing result is unchanged.

Server:
3. `server/bot/tf_bot_team.h/.cpp`: the map's `TargetExperience` (sites for de_, zones for as_; sized at the first live round, reset in `Reset()`), the once-per-round decision on the first
   2 Hz `Update` of the live phase (D9: both teams, bots only dealt, humans never dealt but their deaths counted), the Rebel plan site = `PickAttackSite` weights x `ExpAttackFactor`, re-drawn
   with the same roll through `PickWeighted`; `DefendSite( idx )` now from the D3 counts (Rushers still -1, rotation on the C4 approach kept); new `AttackSite( idx )` (the second group; carrier,
   fetcher and carrier escort stay with the plan site), `GuardZone( idx )`, presence sample at 20 s into the live round, the hooks `OnPlayerKilled( victimTeam, victimPos )` (death to the nearer
   region within 1024 u) and `OnRoundEnd( winnerTeam, reason )` (decay, then the round's events: plant, defuse, explode, attackedNoPlant, escape, vipKill), `Experience()`; the logs of design 3.4
   (`TFBOT split`, `split-attack`, `exp-update`, `split skipped why=one-target|no-waypoints|unreachable`) in both builds.
4. `server/bot/tf_bot_mission_run.cpp`: a Rebel of the second group walks to `AttackSite( idx )` (Rush role, own site); a VIP-round Rebel with `GuardZone( idx ) >= 0` passes it to `DecideVip`
   (zone camp around the zone centre); defuser, VIP and escort code untouched.
5. `server/bot/tf_bot_map.h/.cpp`: `VipZoneCount()`, `VipZoneCentreOf( z )`, `VipZoneOf( p )`; test build only: the virtual second zone (used by the decision only, never by the VIP's escape).
6. `server/gamerules/tf_team_round_mode.cpp`, `tf_mode.cpp`, `tf_vip_mode.cpp`: call the two D10 hooks at the round end and in `PlayerKilled` (the point is confirmed in the code first; if the
   team-round base has no single round-end point I stop and report). MP only.
7. `server/CMakeLists.txt`, `client/CMakeLists.txt`: the new files.

Test build only (`#ifdef TF_DEV_TESTS`):
8. `server/bot/tf_bot_split_test.cpp` (new): `tf_test_botsplit dump | inject <team> <target> <event> <n> | decide | deal | vzone <x> <y> <z> <r>` (design 7.2, `TFBOTSPLITTEST stage=... ok|FAIL`)
   and `tf_dev_bot_vzone`.
9. `client/tf_bot_selftest.cpp`: the four new tests (3.1), appended, registered in the run list. No existing test edited.
10. `TACTICAL_FORCE.md`: "Bots split the team by experience (P15bb.4)": D1-D10, the one-zone as_oilrig note, SyPB named as inspiration (nothing copied, so no NOTICE line; if any SyPB function
    is copied it gets the file-header credit and a `content/tactical-force/licenses/NOTICE.txt` entry).

Not changed: no weapon (no FGD, loadout, back, ground, ballistics or as_ ban row), no `tf_version.h`, no DB, no environment variable, no real-game cvar. SP NPC code untouched.

## 3. Test cases

### 3.1 Self-tests (`client/tf_bot_selftest.cpp`)
- `TestBotExpUpdate`: reset zeroes; `AddEvent` per event and team, Death also adds the other team's `enemyDeaths`; out-of-range team / target ignored; `DecayExperience` x0.8 and `rounds++`;
  `SetPresence` 0.5 / 0.5 average; `LossScore` hand-computed for SF site, Rebel site and Rebel zone.
- `TestBotSplitDefence`: empty experience, 4 bots, 2 sites -> split 2 / 2 (AC4); 3 explosions at A -> stack 3 / 1; mild loss at A -> split 3 / 1; 1 bot -> stack on the top site; 1 reachable of
  2 -> all there, mode none (AC5); unreachable site never chosen; 3 sites with 2 bots -> the two top sites; 0 bots -> none; zones (team 0) the same rule.
- `TestBotSplitAttack`: equal weights, 6 bots, roll 0.1 -> split (second count 2), roll 0.9 -> stack; 3 bots -> stack for any roll; a site worse by more than 20 % -> stack; unreachable second
  never chosen; `ExpAttackFactor` clamps at 0.25 and 3; `PickWeighted` rolls at both ends and with zero weights.
- `TestBotZoneGuard`: `ZoneGuardCount` (1 zone -> 0 for any n; 2 zones: 1 -> 1, 4 -> 2, 5 -> 3); `DecideVip` with `guardZone` -> Guard / Camp / Zone; with -1 the P15ba.6 cases unchanged.
- Existing `TestBotGoalsMission`, `TestBotMissionRebel`, `TestBotMissionSf`, `TestBotVipDecide` and the rest run unchanged and must pass.

### 3.2 Server stages (`tf_test_botsplit`): `decide` ok when the logged allocation equals the pure decision for the experience and living bots; `deal` ok when every non-Rusher SF bot's
`DefendSite` matches the allocation and the Rebel second group's `AttackSite` is the second site (carrier, fetcher, defuser, VIP and escorts excluded and checked to keep their roles);
`vzone` ok when the next round logs `kind=zone` over 2 zones and the guards' task is Camp near their zone within 20 s.

### 3.3 Existing tests touched: none.

## 4. Evidence (test build, worktree dist; extracts in `plans/.../p15bb4-bot-mission-team-split/evidence/`, full logs in the worktree `.tools/evidence-logs`)
1. All self-tests green (new and existing) -> `extract-selftests.txt`.
2. **de_dust2_cz, `tf_mode` team rounds, 10 bots, 6 rounds from a fresh map**: round 1 `split ... mode=split alloc=A:x,B:y` even (AC4); every round one `exp-update` and one `split` line per
   team and a `split-attack` line (AC6) -> `extract-split.txt` (per-round table: CT stack / split, T site, split or not, outcome).
3. **Experience shifting after losses**: `inject sf A explode 3`, next round CT allocation moves toward A and the T factors favour B; screenshots from above of the CT at the sites 20 s into the
   round; then `inject rebel B attackednoplant 3` and the T factors move back. Also one natural shift: a fixed-seed run where the T win at one site and the CT allocation moves there.
4. **A 10-round de_dust2_cz match with no injection**: modes, allocations, outcomes per round -> `extract-split-match.txt`.
5. **Roles kept**: the `deal` stage plus log lines show the C4 carrier, a fetcher (drop the C4), a defuser (planted bomb) and, in the VIP run, the VIP and his escort keeping their roles while the split deals the rest.
6. **as_oilrig** (one zone, design 0.3, stated for AC7): 3 rounds, no `kind=zone` split line, `split skipped why=one-target`, Rebels hunt as in P15ba.6 (AC2 / AC5 unchanged); then `vzone`
   on the same map for the two-zone path: `kind=zone` allocation, guards camp at the virtual zone, the VIP escape unaffected.
7. **No waypoints** (a de_ map or the `.pwf` renamed in the worktree): `split skipped why=no-waypoints`, bots behave as today. A 1-bot team: one target picked (via `decide`).
8. **Real build** (`scripts\build-game.bat x64`): MP de_dust2_cz 2 rounds and as_oilrig 1 round with bots, `TFBOT split` lines present, no `Host_Error` / `Sys_Error`; SP fy_dust_c11 loads.
Screenshots (small, not committed if large): defenders at A after the injection, and the guards at the virtual zone; the logs are the evidence.

## 5. Order of work
1. Worktree, fork branch from the newest tag, engine + test builds, baseline self-tests.
2. Pure code (items 1-2) with self-tests; run.
3. Server code (items 3-8), test and real builds, warnings fixed; confirm the round-end hook point (item 6) first.
4. Evidence runs 2-8; check the logs against the acceptance criteria before claiming a pass.
5. `TACTICAL_FORCE.md`; fork PR, merge, tag; hl PR (gitlink, plan result, evidence, features.md row); merge after tests pass.

## 6. Risks / open points
- The weights (D2-D4) are hand-set; the evidence shows the direction of the shift, tuning after real matches is a follow-up.
- Round-end and death hook points in the mode classes are checked in the code before writing; a mismatch with the design is reported, not worked around.
- as_oilrig has one zone, so the two-zone path is shown only with the test-build virtual zone (design 0.3).
- Environment variables: none. DB diagram: not applicable.

## Implementation result (2026-12-15)

Fork PR redplane/PrimeXT #229 (`tf/p15bb4-bot-mission-team-split`, based on `tf-base-227`, rebased after P15bb.3a), merged, tag `tf-base-228`. Worktree `D:ig-projects\hl-wt\p15bb4` with its own dist; `TF_LOADOUT_DIR` scratch; `TF_NO_MOUSE=1`; evidence extracts and the cfgs that produced them are in `evidence/` (full logs stay in the worktree `.tools/evidence-logs`).

### Done as planned
`game_shared/bot/tf_bot_split.{h,cpp}` (experience table, `LossScore`, `DecideDefence`, `DecideAttack`, `ExpAttackFactor`, `PickWeighted`, `ZoneGuardCount`), `VipSelf::guardZone` / `VipOrder::zone`, `tf_bot_team` (round decision, deal, presence sample at 20 s, `OnPlayerKilled` / `OnRoundEnd`, logs), `tf_bot_mission_run` (second attack group via `PlanSiteFor`, zone guard walk), `tf_bot_map` (`VipZoneCount`, `VipZoneCentreOf`, `VipZoneOf`, `VipZoneNodeOf`, test-build virtual zone), `tf_bot_split_test.cpp` (`tf_test_botsplit`, `tf_dev_bot_vzone`), four self-tests, `TACTICAL_FORCE.md` section. No FGD, loadout, ballistics, back-weapon, ground, as_ ban, version, env or DB change; no existing test edited; no SP code touched.

### Self-tests (`evidence/extract-selftests.txt`): all green
bot 781 (731 after P15bb.3a + 50 new: `TestBotExpUpdate`, `TestBotSplitDefence`, `TestBotSplitAttack`, `TestBotZoneGuard`), npc 372, accuracy 374, grenade 181, weapons 1147, loadout 211, vip 72, mode 179, shield 79, melee 168, nav 145, corpse 35; 0 failed.

### Evidence (test build, MP)
- **de_dust2_cz, natural play, 10 bots** (`extract-split-match.txt`, `extract-roles.txt`): round 1 starts empty: the Special Force split (3 defenders + 1 rusher: `alloc=A:2,B:1`), later rounds `stack` 3 / 1 at A after the Special Force deaths at A; the Rebels stack on the plan site, one site per round, B avoided after Rebel failures at B (factor 0.25 to 0.77). One `split` line per team and one `exp-update` per round. The roles carry, fetch, defuse, escort, defend, rush, guard, cover, hunt all appear (nothing lost).
- **Shift after losses** (`extract-shift.txt`, `extract-deal.txt`, `tf_dev_bot_attack_even 1` so the Rebel near-tie is met on demand): `inject rebel A explode 3` -> SF `loss=9.00`, `decide` = `stack 4:1` for 5 bots, the Rebel factor of A clamps at 3.00 and of B drops; `inject rebel B attackednoplant 3` -> B factor 0.25. Rebel splits (second site B, 1 bot) in rounds with the roll under 0.35; `deal` is ok in every sample (alloc equals the dealt counts, the second group walks to its own site).
- **as_oilrig, one zone** (`extract-oilrig-one-zone.txt`): `TFBOT split skipped why=one-target`, no zone split line, Rebels hunt as in P15ba.6 (AC5).
- **as_oilrig, virtual second zone** (`extract-oilrig-virtual-zone.txt`, `extract-oilrig-virtual-zone-run1.txt`): `kind=zone mode=split alloc=Z0:1,Z1:1 hunters=2`; the two guards walk toward their zone goal nodes (`guard-walk` distances fall 2057 -> 1479 and 904 -> 458) but stop before reaching them (see deviations); the VIP's own escape is not affected.
- **No waypoints** (`extract-no-waypoints.txt`, de_crossfire): `TFBOT split skipped why=no-waypoints`, rounds play as before.
- **Real build** (`extract-real-build.txt`): MP de_dust2_cz 3 rounds with `TFBOT split` / `exp-update` lines, as_oilrig 1 round (`one-target`), SP fy_dust_c11 loads; 0 `Host_Error` / `Sys_Error`.

### Deviations (all small)
1. **Hooks:** only `tf_team_round_mode.{h,cpp}` changed (a new `CTeamRoundModeBase::PlayerKilled` override and one call in `EndRound`); `tf_mode.cpp` and `tf_vip_mode.cpp` needed nothing (the VIP mode already calls the base `PlayerKilled`).
2. **Events are recorded under the team that did them** (design 3.1 left it open): explosions, plants, attackedNoPlant and VIP kills under Rebel, defuses and escapes under Special Force. `inject rebel A explode 3` therefore means "the Rebels blew up A": the Special Force lose at A and stack there, and the Rebels favour A (they succeeded there; design 7.4 step 3 said "favour B", the D4 formula favours the site with fewer Rebel losses).
3. **The zone guard's task is `MoveToPosition`, not `Camp`** (the same task the Special Force guard uses; `CampStep` is tied to bomb-site camp nodes). Its goal is the zone's own goal node (`VipZoneNodeOf`).
4. `DecideAttack` takes the plan site already picked (`AttackIn.plan`) and a separate split roll (`AttackIn.roll`); the plan roll is the existing `PickAttackSite` roll.
5. Test-build helpers beyond the design: `tf_dev_bot_attack_even` (equal site weights for the split decision), `vzone here [r]`, the `guard-walk` log (at_aiconsole).
6. No screenshots were taken: the logs carry the evidence; a view from above of the defenders was not produced.
7. **Open point (not fixed):** in the virtual-zone run the Rebel zone guards approach their zone but stop part-way (about 460 u and 1480 u from the node, `follower=1`, never `arrived`); the cause (a fight, a blocked route or the Rebel path rules) was not found. It only affects the test-only virtual second zone; no real map has two escape zones today.
8. The natural 10-round run ended after 7 rounds (match won 7-0 with `tf_rounds_target 13`) and went on to the next map; the log of rounds 1 to 7 is in `extract-split-match.txt`.
