# P15cl.4 - implementation plan

**Status: PLAN, awaiting approval. Nothing implemented.**

## Human decision (2026-12-25)
The human answered "Defaults OK" to every open question of P15cl.1 to P15cl.6, so the architect's defaults are accepted:
- L4.1 every flashbang counts (a ghost's, the bot's own, a Special Force player's).
- L4.2 a guess from what the bot knows, never the real blind state.
- L4.3 charge range 15 m, only when it arrives before the guessed blindness ends.
- L4.4 charge allowed when another Special Force player sees the bot only if that player is guessed blind too; a non-blind watcher still stops it.
- L4.5 the bot notices a burst within 25 m (heard) or with a clear line from its eye (seen); otherwise it ignores it.

## Branches
- Fork `redplane/PrimeXT`: `tf/ghost-flash-guess-charge` from the latest `tf-base-N` tag (today tf-base-379; fetch and rebase onto the newest tag before tagging, others work in parallel on P15cl.1c / P15cl.2). PR into `master`, tag `tf-base-N+1`.
- `hl`: `features/p15cl4-ghost-flash-guess-charge`, bumps the `game/primext` gitlink, adds this plan and evidence. Own worktree and dist; main checkout's `game/primext` core.worktree untouched.

## Changes (paths under game/primext)
1. `game_shared/bot/tf_bot_ghost.h/.cpp` (pure rules): constants `kGuessBlindMin` 0.5, `kGuessBlindShare` 0.8, `kFlashChargeM` 15, `kFlashChargeSlack` 0.5, `kBurstNoticeM` 25, `kSfFresh` 3 s; `GuessBlindIn`; `GuessBlindLeft` (uses `tf_flashbang::StrengthFor` with facing "toward", never a real player state; NaN/negative -> 0); `FlashChargeWorth`; append `bool guessBlind = false` to `GhostApproachIn`; `NextGhostApproach` rule: after flashWaiting, `guessBlind` and distU <= 15 m -> Charge (no shield step, no flash).
2. `server/tf_player_grenade.cpp`: `TF_FlashBlast` calls `tf_ghost_bot::OnFlashBurst( center, thrower, radius, effectTime )` once per burst, only when `tf_ghost_server::MatchOn()`.
3. `server/bot/tf_bot_ghost_server.h`: declare `OnFlashBurst`.
4. `server/bot/tf_bot_ghost_run.cpp`: ring of 4 bursts; in `GhostRebelStep` (10 Hz) each bot notices a burst of the last 0.3 s once (25 m or clear eye line), guesses every Special Force player it knew of < 3 s before the burst within the burst radius (world trace for wall/eye-blocked from the last known eye), stores `blindGuessUntil[player]`; before the normal target choice picks the nearest worth-charging guessed-blind player (last known position if unseen), sets `guessBlind`; `GhostAttackSafe` "others see me" counts only players not guessed blind; the C4 carrier keeps `kCarrierBlockU`. Charge runs (`attackRun`, `kAtkLatch`) and ends as today. Logs (both builds): `TFBOT ghost-flashguess slot= burst= sf= d= wall= left=|none`, `TFBOT ghost-attack ... why=flash-guess dist= left=`.
5. `server/bot/tf_bot.h`: `blindGuessUntil` per bot.
6. `server/bot/tf_bot_ghost_rebel_test.cpp` (test build only): stages `flash <dist>` (real `TF_FlashBlast` near the Special Force dummy), checks `flashguess yes|no`, `flashcharge`, `noreal`.
7. `client/tf_bot_selftest.cpp`: new self-tests below (register them).
8. `TACTICAL_FORCE.md` (P15cf.10 bullet) and an `hl` plan/evidence update.
No FGD, weapon, catalogue, model or asset change (not a weapon task). No DB, API or env var change. Real build keeps the logic and `TFBOT` lines (gameplay), tests are `TF_DEV_TESTS` only. Multiplayer only (Ghost and bots), SP unchanged.

## Test cases
`TestGuessBlindLeft`: 2 m open -> about 4 s (0.8 x effect); 14 m -> 0; thick wall -> lower than open; eye blocked -> 0; strength exactly at 0.5 (edge) -> counted, just below -> 0; sinceBurst past the end -> 0; sinceBurst 0 vs later decreases left; NaN/negative inputs -> 0; result independent of any real state (pure).
`TestFlashChargeWorth`: 15 m inclusive yes, 15.1 m no; time test at 250 u/s (arrive 0.5 s before end ok, after no); left 0 -> no; NaN -> no.
`TestGhostApproachGuessBlind`: guessBlind at 14 m -> Charge for every style (stalk, shield front, shield back, flash); with flashWaiting -> Flash/wait first; beyond 15 m -> the old order; guessBlind false -> old order unchanged.
Live (`tf_test_ghostrebel`): flash near dummy -> guess made, charge with `why=flash-guess` within 0.5 s at >= 200 u/s; far burst (> 25 m, no line) -> no reaction; burst at a dummy behind a wall / far -> `flashguess no`; dummy real flash state forced off -> identical guess; watcher not guessed blind -> charge refused, watcher guessed blind -> allowed; guess wrong (not blinded) -> fight-back path as before; no flashbang -> P15cf.10 / P15cj.1 approach unchanged.

## Existing tests touched
None (`TestGhostApproach` aggregate init stays valid, field appended with a default).

## Evidence
Test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `tf_mode ghost`, bots, `TF_LOADOUT_DIR` scratch, no mouse capture or focus steal: self-test output, `tf_test_ghostrebel` lines, natural matches on cs_italy_cz and de_dust2 with `ghost-flashguess` and `why=flash-guess` lines plus kills within 5 s, screenshots of a ghost running in after a burst; real-build smoke run (`smoke-map.bat`, quiet engine.log).

## Needs the human's approval
Only this plan (design questions already answered). Note for the human: `TACTICAL_FORCE.md` and the P15cl.5 group-boldness task touch the same ghost step file; merge order with P15cl.1c / .2 / .5 may need a rebase.

## Implemented (2026-12-25)
Fork PR redplane/PrimeXT#386, tag tf-base-386 (rebased on tf-base-385, which includes P15cl.1c = 384). Deviations: the live stage is `burst <m>` (the existing `flash <0|1>` stage name was taken); a wall of any thickness with an open eye line does not lower the afterimage (the flashbang rule: only a blocked eye line does), so `TestGuessBlindLeft` asserts that instead of "wall -> lower"; an unseen guessed target is run to at its last known place (never its real position).
Results: tf_bot_selftest 1569/0, tf_ghost_selftest 125/0 (`evidence/selftest.log`); tf_test_ghostrebel on cs_italy_cz and de_dust2_cz all ok (guess yes + flash-guess charge at 253-256 u/s; burst 16 m away: no guess, no charge; dummy evicted 90 m: guess still made, noreal ok; no flash: nocharge) (`evidence/live-l3.log`, `live-l4.log`); natural match on cs_italy_cz: `ghost-flashguess` then `ghost-attack why=flash-guess` (`live-l5.log`); real build x64 builds, smoke-map cs_italy_cz: logcheck OK. Not run: a real-build multiplayer Ghost smoke.
