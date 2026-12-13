# P15ba.9 - Bots are blinded by flashbangs: implementation plan

Developer, 2026-12-13. Fork PR `redplane/PrimeXT` #220 (merged), tag `tf-base-219`. Design: `architecture-design.md` (READY, no open questions). The human approved the description and the design and delegated the plan gate ("I only care about the final result"): the plan is approved and was implemented without a stop.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ba9-bot-blindness` from tag `tf-base-218`, PR into `master`, merge, tag `tf-base-219`.
- `hl`: `features/p15ba9-bot-blindness` from `origin/main`: gitlink `game/primext` -> `tf-base-219`, this plan + evidence (cfgs and log extracts, no screenshots), the `features.md` row.

## Changes (fork)
- `game_shared/bot/tf_bot_blind.{h,cpp}` (new, pure, both DLLs): `BlindLevel`, `SightAt`, `DeafAt`, `BlindFireChance`, `BlindFireAllowed`, `DecideBlindBurst`, `FacedLookYaw`, `BackTurned`, `PickRetreatNode`, constants of design 3.2.
- `game_shared/bot/tf_bot_types.h` (`TaskId::Retreat` appended before `Count`), `tf_bot_tasks.cpp` (`DefaultDesire( Retreat )` 96).
- `server/tf_player_grenade.cpp`: `TF_FlashBlast` no longer skips bots in the eye loop; a bot is handed to `tf_bot_manager::OnPlayerFlashed` (the human branch, `TFFLASH send`, `TF_ApplyFlash`, is untouched); log kind `bot`. Test build: `tf_dev_flash_spare_host 1` skips slot 1 (the evidence camera).
- `server/bot/tf_bot_manager.{h,cpp}`: `OnPlayerFlashed`; test cvars `tf_dev_bot_blindfire`, `tf_dev_flash_spare_host`.
- `server/bot/tf_bot.{h,cpp}`: the flash state, `Face m_face`, `RetreatState`, `StepWalk` facing (D4), `Send` adds the retreat's blind-fire button, task name `retreat`.
- `server/bot/tf_bot_retreat.cpp` (new; the design's `tf_bot_blind.cpp` name would collide with the shared file's object name): `OnFlashed`, `SightNow`, `ReactionNow`, `BlindCheck` (10 Hz sight edge, pushes / ends the task), `BeginRetreat`, `EndRetreat`, `PickRetreat`, `BackAway`, `BlindFireStep`, `RetreatStep`.
- `server/bot/tf_bot_perception.cpp`: no Seen loop while Blind, no Heard loop while Deaf. `tf_bot_brain.cpp`: `BlindCheck` call, `Retreat` dispatch, `ReactionNow` for `CanAimAt`, the last seen enemy, `WalkTo` direct facing, no idle reload while retreating, state reset in `ClearKnowledge`.
- `server/bot/tf_bot_blind_test.cpp` (new, test build): `tf_test_botflash`.
- `client/tf_bot_selftest.cpp` (test build): `TestBotBlindLevel`, `TestBotBlindFire`, `TestBotRetreatPick`, `TestBotFacedLook`.
- `TACTICAL_FORCE.md`: Flashbang "Known issues" line, new section "Blinded bots (P15ba.9)".
- No CMake edit (the source lists are globs). No FGD, loadout, data file, version, new weapon. No database. No environment variable. No new cvar in the real game.

## Tests
- Self-tests: 42 new checks in `tf_bot_selftest` (485 passed, was 443); all 29 suites 0 failed (`evidence/selftests-summary.txt`, `extract-selftest-blind.txt`).
- Live `tf_test_botflash` stages (`TFBOTFLASHTEST`), every one ok: `flashcheck` the bot's strength equals the human formula for the bot's eye (0.887 vs 0.887), blind open and behind, not blind behind a wall (human img 0.000, `blocked=1`); `nosee` no new sighting and no aim while blind; `deafcheck` no Heard note under the muffle; `retreatcheck` started, view never more than 90 degrees off the threat after 1 s (max-back 0 to 3), node out of the line of fire (cover=1) or backing away; `blindfire` 2 bursts with a rifle and the roll forced, none with a USP, none when the roll is lost; `recover` `retreat end why=sight`, task back to fight.
- Existing tests touched: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=.tools/loadout/p15ba9`, `TF_NO_MOUSE=1`, 1600x900 via `run.bat`; cfgs and extracts in `evidence/`; screenshots under `.tools/shots/p15ba9`, not committed)
1. Self-tests green (above).
2. MP de_dust2_cz, `tf_mode classic`, 3 bots (`p15ba9_flash.cfg`, `extract-flash.txt`): open / behind / wall / pistol / roll-lost stages, all ok. Screenshot sequence: a blinded bot backing away while facing the thrower, one with the AK firing blindly (tracers).
3. MP as_oilrig, 8 bots, 8 flash volleys and a round restart (`p15ba9_oilrig.cfg`, `extract-oilrig.txt`): 143 `TFBOT flashed`, 55 `retreat end why=sight`, 36 blind-fire lines, no `Host_Error`; the host himself flashed by the bots' blasts: `TFFLASH send p=1` as before.
4. Human regression: `tf_test_flashbang 1` synchronous checks ok on dust2 (`extract-flash.txt`); `TFFLASH send` unchanged. The map checks need `tf_flashtest`, which is not built in this worktree (SKIP as designed).
5. MP de_dust2_cz bomb round with 6 bots and flash volleys (`p15ba9_dust.cfg`, `extract-dust2.txt`): 47 flashes, 35 retreats ended by sight, no `Host_Error`, roles as before.
6. Real build smoke: MP dust2 classic, 6 bots, the host throws flashbangs (`p15ba9_real_mp.cfg`, `extract-real-mp.txt`): two bots blinded, both `retreat end why=sight`, no `Host_Error`; SP fy_dust_c11 loads (`extract-real-sp.txt`).

## Deviations from the design (found by the evidence)
- The server file is `tf_bot_retreat.cpp`, not `tf_bot_blind.cpp` (same object name as the shared file).
- The threat is the nearest enemy ENTITY seen in the 3 s before the flash (`m_lastSeenPos`, kept by the brain), else a Seen / LastSeen / Team entity entry, else the burst point. Heard and Hit notes are not threats (the blast's own noise and damage put the "threat" 64 u in front of the bot), and the memory entry of a stale sighting is overwritten by the lenient Server note, so the memory alone lost him.
- `PickRetreat` verifies the chosen candidate with a path search instead of searching every candidate (the per-frame search budget is 8): up to 3 searches a frame, `Busy` retries next frame, rejected nodes are remembered. It also rejects a node whose first three path nodes lead toward the threat (without it the bot walked up to him first).
- The `TFBOT retreat step` line (test build, developer 2) logs view-off and away-speed every 0.25 s; `tf_test_botflash` gained `god`, `seecontrol`, `give` and a placing `setup <thrower#> <mode> [dist]`; a test-only `tf_dev_flash_spare_host`.
- Friend-in-line blind fire is covered by the pure `DecideBlindBurst` self-test only (no live teammate-in-line stage); `FriendInLine` is the existing, evidence-proven helper.
- On a spot with no node that passes the filter the bot backs straight away (stages `behind`, `pistol`): both paths are exercised live.
