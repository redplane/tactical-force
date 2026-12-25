# P15cl.5 - implementation plan

**Status: PLAN, awaiting approval. Nothing implemented.**

## Human decision (2026-12-25)
The human answered "Defaults OK" to every open question of P15cl.1 to P15cl.6, so the architect's defaults are accepted:
- L5.1 group = living ghosts (bots and human ghosts count, only bots obey) each within 8 m of another member (a chain), at most 96 u apart in height.
- L5.2 inside a group the flash guesses and the Special Force players' last known positions are shared (guesses and positions only).
- L5.3 attackers spread: nearest guessed-blind player with fewer than 2 attackers, else the nearest.
- L5.4 a group charge goes although non-blind watchers see a member, while the group has more members than watchers (N > K).
- L5.5 a group may throw a flashbang on purpose to start a rush (one member, target within the 12 m throw range), one flash per group at a time.

## Adjustments to the design after P15cl.4 / P15cl.2 / P15cl.1c merged (read at tf-base-387)
- P15cl.4 already has per-bot `g.blindGuessUntil[]` (made in `GhostNoticeBursts`), `GhostGuessTarget` (nearest guessed-blind player worth the run, last known position), `FlashChargeWorth`, and the "others see me" test that skips guessed-blind watchers (`GhostRebelStep`). P15cl.5 builds on these: no new burst ring.
- Group merge happens in `GhostNoticeBursts` after each bot has guessed: a second pass (`GhostShareGuesses`) copies, for every bot of the same group, the max `blindGuessUntil[sf]` of the members (a bot that did not notice the burst gets the group's guess). Last known positions come from `tf_ghost_bot::GroupKnows` (a read-only query over the members' `m_mem`, fresh < `kSfFresh`); the bot's own `m_mem` is never written. `GhostGuessTarget` takes an optional group query for the position when its own memory has none.
- `GhostGuessTarget` gets a group variant: candidates are ranked by `PickGroupTarget` using per-group attacker counts for the current burst (kept in the group record, reset when the burst id changes).
- "others see me": for a bot in a group of 2+, the boolean `others` becomes the count of non-guessed-blind watchers; `GroupChargeSafe( size, watchers )` replaces "nobody else sees me" (a lone ghost keeps P15cl.4's rule, unchanged). The target's own view (`inHis`) and the C4 carrier's `kCarrierBlockU` rule stay.
- Reusable for P15cl.6 (low-health group flee): the group record is a small public API in `tf_bot_ghost_server.h` (`GroupOf`, `GroupSize`, `GroupMembers( group, out[], max )`, `GroupHealthWeak` is NOT added here); groups are refreshed by `tf_ghost_bot::Frame` every 0.5 s so P15cl.6 only reads them.

## Branches
- Fork `redplane/PrimeXT`: `tf/ghost-group-flash-attack` from the newest `tf-base-N` tag (tf-base-387 today; fetch, and rebase onto the newest tag before tagging: P15cl.3 and P15cl.6 touch the same ghost files). PR into `master`, tag `tf-base-N+1`.
- `hl`: `features/p15cl5-ghost-group-flash-attack`, bumps the `game/primext` gitlink, adds this plan and evidence. Own worktree and dist; main checkout's `game/primext` core.worktree untouched.

## Changes (paths under game/primext)
1. `game_shared/bot/tf_bot_ghost.h/.cpp` (pure): `kGhostGroupLinkM` 8, `kGhostGroupDzU` 96, `kGroupAttackersPerSf` 2, `kGroupFlashStartM` 12; `GhostGroups` (connected components, NaN alone), `PickGroupTarget`, `GroupChargeSafe`, `GroupFlashStartAsk` (pure: the member that throws first = nearest to the target among members that hold a flash, none when busy).
2. `server/bot/tf_bot_ghost_server.h`: `GroupOf`, `GroupSize`, `GroupMembers`, `GroupKnows`, `GroupFlashBusy`, `NoteGroupFlash`.
3. `server/bot/tf_bot_ghost_run.cpp`: group table rebuilt in `tf_ghost_bot::Frame` every 0.5 s (log `TFGHOST group id= members=` on a change only); guess sharing; group target and attacker counts; `GroupChargeSafe` in the watcher test; one flash per group (a bot of a group whose group flash is busy sets `flashDone` and logs `skipped why=group-flash-busy`; the thrower calls `NoteGroupFlash` when its throw is in progress / thrown, until burst + 1 s); group start ask. Logs (both builds): `TFBOT ghost-attack ... why=group-flash group= size=`, `TFBOT ghost-flash slot= target= ask group=`.
4. `server/bot/tf_bot.h`: `GhostRebel` gets `group`, `groupSize`, `groupAttackBurst` fields.
5. `server/bot/tf_bot_ghost_rebel_test.cpp` (test build only): setup with 2 and 3 ghost bots (`setup ... group <n>`), checks below.
6. `client/tf_bot_selftest.cpp`: new self-tests, registered.
7. `TACTICAL_FORCE.md` (P15cf.10 / P15cl.4 bullet and a group paragraph).
No FGD, weapon, catalogue, model or asset change (not a weapon task). No DB, API or env var change. Gameplay logic and `TFBOT` lines in both builds, tests `TF_DEV_TESTS` only. Multiplayer only (Ghost, bots); single-player unchanged; lone ghost unchanged.

## Test cases
`TestGhostGroups`: 2 at 7.9 m -> one group; 8.1 m -> two; chain of 3 at 7 m steps -> one; height 100 u -> apart (95 u together); NaN alone; n = 0 -> 0; ids stable 0..; n = 1.
`TestPickGroupTarget`: spread over 2 players (second bot goes to the second), cap of 2 reached -> next player, all full -> nearest worth, none worth -> -1, ties -> lower index, `leftS` 0 never picked, empty -> -1.
`TestGroupChargeSafe`: size 1 -> false, 2 vs 0 -> true, 2 vs 1 -> true, 2 vs 2 -> false, 3 vs 2 -> true, negative -> false.
`TestGroupFlashStartAsk`: busy -> none; nearest holder chosen; no holder -> none; target beyond 12 m (inclusive 12 yes) -> none.
Live (`tf_test_ghostrebel`, 2 and 3 ghost bots): `check group <n>` groups formed and logged; `check groupcharge <n>` n bots charge within 0.5 s of a burst, one of them having seen nothing itself; spread over two blinded dummies (not 3 on one); a watcher not blind with group of 2 -> no charge (2 vs 2), with group of 3 -> charge; `check onegroupflash` one throw per group, others `group-flash-busy`; lone bot -> P15cl.4 behaviour byte-for-byte (`noreal` still passes); members 9 m apart -> no sharing.

## Existing tests touched
None (new fields appended with defaults; P15cl.4 stages and checks stay as they are).

## Evidence
Test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `tf_mode ghost`, bots, `TF_LOADOUT_DIR` scratch, no mouse capture or focus steal, own dist: self-test output, `tf_test_ghostrebel` lines, natural matches on de_dust2 and cs_italy_cz with `TFGHOST group` and `why=group-flash` lines and kills within 5 s of a burst, reveal-on screenshot sequence of a group rush; real-build smoke run (`smoke-map.bat`, quiet engine.log).

## Needs the human's approval
Only this plan (design questions already answered "Defaults OK"). Merge-order note: P15cl.3 and P15cl.6 touch `tf_bot_ghost_run.cpp`; rebase onto the newest tag before tagging.

## Result (implemented; fork PR redplane/PrimeXT#388, tag tf-base-388)
- Approved by the human 2026-12-25. Built from tf-base-387 (no newer tag existed at merge time, so P15cl.3 was not in the base; rebase/retest is the later merger's job).
- Deviations from the plan: `GroupFlashBusy( group, now, exceptEnt )` takes the asking member; `GroupFlashStartAsk` is decided in `CTfBot::GhostGroupHolds`; added `tf_ghost_bot::RefreshGroups()` (the live checks call it after placing a bot) and a test-only `group ... away` stage. P15cl.6 reads `GroupOf` / `GroupSize` / `GroupMembers`.
- Tests: `tf_bot_selftest` 1608 passed, 0 failed (new: TestGhostGroups, TestPickGroupTarget, TestGroupChargeSafe, TestGroupFlashStartAsk); `tf_ghost_selftest` 125 passed. Live `tf_test_ghostrebel` on cs_italy_cz (test build, tf_mode ghost, 2 Rebel bots + SF dummy, scratch TF_LOADOUT_DIR, run l5): groupformed ok, groupguess ok (the unseen second bot got the guess from the group, `TFBOT ghost-groupguess`), groupcharge ok (0.07 s after the burst, `why=group-flash group=0 size=2`), onegroupflash ok (thrown=1, skipped=1 `group-flash-busy`), lone-style flashcharge ok (top speed 254.7 u/s). Note: the host player (a ghost) also joins the group in the scene (humans count), so the S3 scene is a group of 2, not a lone ghost; the lone path is the unchanged P15cl.4 code, covered by the P15cl.4 checks.
- Real build smoke (`smoke-map.bat cs_italy_cz 45`): logcheck engine log OK.
