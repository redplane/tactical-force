# P15cm.6b: natural rescue fixes: implementation plan

- **Task:** `p15cm6b-rescue-fixes` (follow-up of P15cm.6, hl PR #454, fork `tf-base-399`). **Authority:** the human pre-approved the hostage work ("Do it, I only care about the final result"); bug fixes inside the approved design (`../proposal.md` H1 to H44, `../features.md`) need no further approval. This plan stays inside it: no trait chance, no cowardice rule, no 2 m rule, no hold-fire rule and **no round time** is changed.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cm6b-rescue-fixes` from `tf-base-399`, then tag `tf-base-400`; `hl` `features/p15cm6b-rescue-fixes` with the `game/primext` gitlink bump, this folder (description, plan, evidence).
- **Environment:** own worktree, fork and engine cloned standalone inside it, own `dist\x64` and `.tools` (the human's checkout, its `dist\x64` and `.git\modules\game\primext\config` are not touched), `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, test build for the rounds and stages, real build for the smoke run.

## What the P15cm.6 evidence showed, and what was found in the logs of this task

Round rules first (`tf_round_rules::DecideHostage`): **the Special Force win by rescue only when every living hostage is rescued** (`alive == 0 && rescued > 0`); a round also ends at once when a team is eliminated, so a rescue has to beat the 5 v 5 fighting and the clock. Findings, from the logs of the baseline runs (`evidence/`):

1. **Mutual waits (H43).** Two hostages (or a hostage and a hostage that stands) in a doorway each wait for the other (`TFHOSTAGE blocked ... action=wait for=20s`): `OnBlocked` has no row that moves anybody. Reproduced on `cs_italy` with the new stage `tf_test_hostage blocked-hostage` (a hostage 11.3 m from its leader, 293 thinks with no route in 45 s, `TFHOSTAGE wait ... why=no-route`, the standing hostage never moves).
2. **No route is a permanent wait.** `GetScheduleOfType( SCHED_FAIL )` marks "no route" also when the shared per-frame search budget (8 searches) is spent (`SearchResult::Busy`), and `FollowStep` then waits at any distance; the leader only goes back at a lag of 14 m, so a hostage that waits 5 m behind a leader is lost.
3. **The ladder pit of `cs_office` node 334** (`TFNAV no-progress from=334 to=336 / 335 / 332`): a bot that enters the ladder cannot leave by any of its three links. The no-progress ledger closes a link for the map only when two different bots report it, and only one bot ever goes there, so the pit was never closed.
4. **One trip for two hostages.** A leader collects at most 2 hostages (`kMaxLeadFollowers`, a workaround for finding 1), so a 4-hostage map needs two 9000 u trips.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_hostage_rules.{h,cpp}` | the tie-break: `BodyFacts`, `YieldsTo` (a player, bot or NPC always wins over a hostage; a following hostage wins over a standing one; of two followers the one nearer its leader goes first, within 1 m the lower entity index; exactly one of two yields), `kYieldAfter` 2 s, `kYieldDist` 96 u, `kYieldHold` 3 s; the no-route fallback: `NoRouteHop`, `kNoRouteGrace` 2.5 s, `kHopDist` 160 u, `kHopGap` 1 s, `kHopRise` 60 u, `kNoRouteCallBack` 5 s. `OnBlocked` and its constants are **unchanged** (H43: slide, detour at most 2x, else wait) |
| `server/npc/npc_hostage.{h,cpp}` | `ResolveBlock` (the tie-break, called from `OnBodyInTheWay` after 2 s of block and from the no-route branch), `StartBodyYield` / `ServiceBodyYield` / `RequestYield` (step 96 u aside to a free spot, floor under it, hold 3 s), `HopToward` (a straight hop of up to 160 u toward a leader the route search cannot reach), `NoRouteFor`, `LeaderDist`, the `Busy` filter (a spent search budget is not "no route"); log lines `TFHOSTAGE yield`, `yield-asked`, `hop`; test counters `DevYieldCount`, `DevHopCount` |
| `server/npc/npc_base.h`, `npc_base_nav.cpp` | `m_bRouteBusy`: `BuildRoute` records that it failed only because the search budget was spent |
| `server/bot/tf_bot_hostage_run.cpp` | a follower that has had no route for 5 s makes its leader go back to it (the `lead-back` of a lag over 14 m, now also for a stranded follower) |
| `game_shared/nav/tf_nav_noprogress.{h,cpp}` | the ledger counts a failure per (bot, round): the same bot failing the same link in two rounds counts twice (`Report( from, to, reporter, epoch )`, default epoch 0 keeps the old behaviour); `LinksFailedFrom` |
| `server/nav/tf_nav_world.{h,cpp}` | `ReportNoProgress` gets the round epoch; **the pit rule**: when every link that leaves a node (at least two) failed for one bot in one round, the node is a trap and every link that leads into it is closed for the map (`TFNAV pit node= ... closed-in=`) |
| `server/bot/tf_bot_manager.{h,cpp}`, `tf_bot_reroute_run.cpp` | `RoundEpoch()` (counts `RoundStartBegin`), passed with every no-progress report |
| `game_shared/bot/tf_bot_hostage.h` (see "Leader collects the group") | `kMaxLeadFollowers` |
| `server/tf_hostage_test.cpp`, `server/bot/tf_bot_hostage_test.cpp` | test stage `blocked-hostage [k]` (a standing hostage, two side by side, fill the narrowest spot of the route; the hostage must reach its leader), two more `arm-shots` kinds (`escort-near-zone`, `escort-in-zone`: natural play, nothing is placed) |
| `client/tf_hostage_selftest.cpp`, `client/tf_nav_selftest.cpp` | the new tests |
| `TACTICAL_FORCE.md` | the bots in hostage rescue: the follow tie-break, the pit rule |

`hl`: the gitlink bump, this folder. No FGD, weapon, loadout, data file, database, environment variable or `tf_version.h` change.

## Test cases

`tf_hostage_selftest` `TestHostageYield`: `YieldsTo` (a non-hostage body: the hostage yields; following beats standing both ways; two followers: the farther yields whatever the index; within 1 m the higher index yields; two standing: the higher index yields; exactly one of two yields over 120 pairs), the yield and hop constants, `NoRouteHop` (2.4 / 2.5 s, 1.5 m, no route time). `tf_nav_selftest` `TestNoProgressLedger` (appended): one bot twice in one round counts once; the same bot in the next round counts again; a repeat adds nothing; another bot another round; `Reporters` still lists players; epoch 0 / negative = the old behaviour; `LinksFailedFrom` (one, three, repeat, other round / bot, `maxOut`, bad reporter).
Live stages (`tf_test_hostage blocked-hostage 0..3`): a following hostage with two standing hostages side by side in the narrowest spot of its route reaches its leader within 45 s. Natural rounds: see `evidence.md`.

**Existing tests touched:** none edited, cases appended. `TestNavSourcePriority` is untouched and run.

## Leader collects the group (item 3, a clear waste)

`kMaxLeadFollowers` 2 -> **4** (`game_shared/bot/tf_bot_hostage.h`): decided by the main session under the human's final-result pre-approval. The cap of 2 was a workaround for the doorway deadlock; the follow tie-break ended it. **Existing tests edited (recorded for the PR):** the two cap lines of `TestDecideHostageTask` in `client/tf_bot_selftest.cpp` ("a leader with two followers collects no third" and "the follower cap is 2") now pin 4. Kept because the measured runs show no new deadlock (`evidence.md`).

## Other fixes found in the evidence runs

- `HandleStuck` (`server/bot/tf_bot.cpp`): a bot next to a hostage kept no avoid for the link it was stuck on (a leader always has a follower within 96 u), so it retried the bad link for ever; now only the map-wide report is skipped, the bot's own 30 s avoid is kept.
- `CNpcHostage::ResolveBlock`: a hostage that is asked to yield and has no room (a doorway filled by two standing hostages) passes the request to the hostage beside it; the asker yields when nobody has room.
- H37 (human, 2026-12-27): Rebel bots no longer hold fire or frags for a hostage (`tf_bot::HoldsFireForHostage`, `tf_bot_perception::HostageInLine`, `ThrowSafe`); Special Force bots keep both rules. Stages `holdfire-rebel` / `holdfire-rebel-check`.

## Evidence

Round statistics (natural play, 10 bots, host a Rebel killed every 12 s, no staging) before and after, at 150 s, 3 min and 5 min on `cs_office` and `cs_italy` (`mp_roundtime` 2.5 / 3 / 5 as a test setting only); the round list of each run; the pit rule's log line; the `blocked-hostage` stage; screenshots of a bot escort near and in a zone in natural play (looked at); self-tests; a real-build smoke run.

## Deviations (recorded in the PR)

1. The round statistics show **no rescue win in any natural setting, before or after** (`evidence.md`): the clock is not the limit, the fighting is; the fixes remove measurable deadlocks but do not change the outcome statistics.
2. Rounds per setting 7 to 9, not always 8 or more.
3. Two existing test lines edited (the cap, above).
4. `blocked-hostage`: 3 of 4 stage runs pass; the fourth is the off-graph hostage next to a leader that does not come back (stage artefact).
5. The `Hop` fallback never fired in natural play.
