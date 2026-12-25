# P15cl.4 - A ghost bot attacks the Special Force players it guesses a flashbang has blinded - architecture design

**Status: AWAITING HUMAN CONFIRMATION** (questions L4.1 - L4.5). Nothing is implemented. No existing test changes.

- **Task:** `p15cl4-ghost-flash-guess-charge` (P15cl.4, item 1 of the human's 2026-12-25 Ghost feedback; feature F15cl.4).
- **Depends on:** P15cf.10, P15cf.11, P15cj.1, P15ag (flashbang strength rules).
- **Goal:** every flashbang burst near the ghosts becomes a charge on the Special Force players the ghost bots guess are blinded.
- **Single-player / multiplayer:** keyed on `tf_ghost_server::MatchOn()` / `IsGhost()`; bots and Ghost are multiplayer only.

---

## 0. QUESTIONS for the human

| # | Question | Architect's default |
|---|----------|---------------------|
| L4.1 | Which flashbangs count: only a ghost's (the bot's own and a teammate's), or also one thrown by the Special Force (which no longer blinds a ghost)? | Every flashbang (any burst is a chance). |
| L4.2 | "guesses": the bot guesses from what it knows (the burst point, where it last saw or heard each Special Force player, walls between), not from the player's real blind state? | Yes, a guess; it can be wrong. |
| L4.3 | How far may a ghost run for a guessed-blind player? Today a ghost charges only within 10 m. | Up to 15 m (the flashbang's radius), when it gets there before the guessed blindness ends. |
| L4.4 | May it charge even when another Special Force player could see it? | Yes when that other player is guessed blinded too; a Special Force player who is not guessed blind and has the bot in view still stops the charge (a solo ghost is careful; P15cl.5 makes a group bolder). |
| L4.5 | Does the bot need to see the burst, or is hearing it enough? | Seeing (a clear line to the burst) or within 25 m (heard); a ghost bot farther away and without a line ignores it. |

---

## 1. What exists (fork `tf-base-379`)

- `server/tf_player_grenade.cpp` `TF_FlashBlast`: the burst, its damage, and per living player the strength by `tf_flashbang::StrengthFor( def, in )`
  (distance, wall thickness, eye blocked, facing: facing away is only -5 %); a living ghost is skipped (P15cj.1).
- `server/bot/tf_bot_ghost_run.cpp` `GhostRebelStep`: the target must be Seen within 0.6 s; `GhostAttackSafe` (pure) charges within `kChargeM` 10 m
  when nobody else sees the bot and the target is unaware or busy, where busy includes **the real** `tf_radar_server::IsFlashed`.
  `NextGhostApproach` (pure) orders Stalk / ShieldFront / ShieldBack / Flash / Charge; after its own flash the bot waits for the burst (`flashWaitUntil`).
- `tf_bot::GhostApproachIn` is aggregate-initialised in the self-test `TestGhostApproach`; a field **appended** with the default `false` keeps every existing check.

## 2. Design

### D1 - the burst event
- `TF_FlashBlast` calls `tf_ghost_bot::OnFlashBurst( center, thrower entindex, def.blastRadius, def.effectTime )` once per burst, only when
  `tf_ghost_server::MatchOn()` (no effect elsewhere). It stores the burst (time, centre, radius, effect time, thrower team) in a small ring of 4 bursts.

### D2 - the guess (pure)
- `GuessBlindIn { float distU; float wallU; bool eyeBlocked; float sinceBurst; }` (distU = burst to the Special Force player's **last known**
  eye, wallU / eyeBlocked from a world trace burst -> that eye; the server asks only about players the bot knew of less than `kSfFresh` 3 s before the burst).
- `float GuessBlindLeft( const tf_grenade::Def &flash, const GuessBlindIn &in )`: strength = `StrengthFor( flash, { distU, wallU, eyeBlocked,
  facing toward } ).afterimage` (facing changes only 5 %, so the guess assumes "toward"); if strength < `kGuessBlindMin` 0.5 -> 0; else
  `kGuessBlindShare` 0.8 x `EffectDuration( strength, effectTime )` - sinceBurst, at least 0. Nothing in it reads a player's real state.
- `bool FlashChargeWorth( float pathU, float leftS )`: pathU <= `kFlashChargeM` 15 m and pathU / `tf_speed::kGhostRunSpeed` + `kFlashChargeSlack` 0.5 s <= leftS.

### D3 - who reacts (server, in `GhostRebelStep`, 10 Hz)
- A ghost bot reacts to a burst of the last 0.3 s when it is within `kBurstNoticeM` 25 m of it, or has a clear line from its eye to it (L4.5); each burst
  once per bot.
- For each Special Force player in its memory (Seen / LastSeen / Heard younger than 3 s at the burst) within the burst radius it computes
  `GuessBlindLeft`; the result is kept per bot as `blindGuessUntil[player]`.
- Log (both builds): `TFBOT ghost-flashguess slot=<n> burst=<id> sf=<p> d=<m> wall=<m> left=<s>|none`.

### D4 - the charge
- In `GhostRebelStep`, before the normal target choice: if a guessed-blind Special Force player exists with `FlashChargeWorth( path, left )` (path =
  straight line x 1.3, as `kRouteFactor`; the real path is used by the follower), the bot takes the nearest one as its attack target even when it does
  not see him now (it uses his last known position, as the back-shield hold does), and the approach input gets `guessBlind = true`.
- `NextGhostApproach`: one new rule, checked right after (1) flashWaiting: `guessBlind` and distance <= 15 m -> Charge (no shield step, no flash). The
  new field is appended to `GhostApproachIn` (default false), so the existing order is unchanged when it is false.
- `GhostAttackSafe`'s "another Special Force player sees me" input counts only players who are **not** guessed blind (`others` in `GhostRebelStep`).
- The charge runs (P15cf.11 `attackRun`), keeps the `kAtkLatch` latch, and ends as today (the kill, the latch over, or the flee rule).
  The carrier (C4) never takes a flash charge beyond `kCarrierBlockU` (unchanged rule).
- Log: `TFBOT ghost-attack slot=<n> target=<p> why=flash-guess dist=<m> left=<s> ...` (the existing line with a new `why`).

## 3. Database changes
None.

## 4. API changes
None (server only; no user message).

## 5. Environment variables
None.

## 6. Tests to define

- `client/tf_bot_selftest.cpp`: `TestGuessBlindLeft` (at 2 m open: strength near 1 -> about 4 s; at 14 m: below 0.5 -> 0; behind 0.3 m of wall -> lower;
  eye blocked -> 0; sinceBurst past the end -> 0; NaN inputs -> 0), `TestFlashChargeWorth` (15 m edge inclusive, 15.1 m no; the time test at
  250 u/s), `TestGhostApproachGuessBlind` (new cases: guessBlind at 14 m -> Charge for each style; guessBlind with flashWaiting -> Flash first;
  guessBlind beyond 15 m -> the old order).
- `server/bot/tf_bot_ghost_rebel_test.cpp` (`tf_test_ghostrebel`): new stages `flash <dist>` (a flashbang burst through the real `TF_FlashBlast` at a
  point near the Special Force dummy), checks `check flashguess <yes|no>` (the guess made / refused), `check flashcharge` (a charge with
  `why=flash-guess` within 0.5 s of the burst, running >= 200 u/s), `check noreal` (the guess is the same with the dummy's real flash state forced off).
- **Existing tests that must change:** none (`TestGhostApproach` checks stay; the field is appended).

## 7. Files to create / change

- `game/primext/game_shared/bot/tf_bot_ghost.{h,cpp}` (D2, D4 pure), `game/primext/server/tf_player_grenade.cpp` (the D1 call),
  `game/primext/server/bot/tf_bot_ghost_run.cpp` (D1 store, D3, D4), `tf_bot_ghost_server.h` (`OnFlashBurst`), `tf_bot.h` (`blindGuessUntil`),
  `game/primext/server/bot/tf_bot_ghost_rebel_test.cpp`, `game/primext/client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md` (P15cf.10 bullet).

## 8. Contract

```cpp
namespace tf_bot {
constexpr float kGuessBlindMin = 0.5f, kGuessBlindShare = 0.8f, kFlashChargeM = 15.0f, kFlashChargeSlack = 0.5f, kBurstNoticeM = 25.0f;
struct GuessBlindIn { float distU; float wallU; bool eyeBlocked; float sinceBurst; };
float GuessBlindLeft( const tf_grenade::Def &flash, const GuessBlindIn &in );	// seconds of guessed blindness left, 0 = not blind
bool FlashChargeWorth( float pathU, float leftS );
struct GhostApproachIn { GhostShieldStyle style; bool hasFlash, flashDone, flashWaiting; float distU; bool attackSafe, targetAware; bool guessBlind = false; };	// guessBlind appended
}
namespace tf_ghost_bot { void OnFlashBurst( const Vector &center, int thrower, float radiusU, float effectTime ); }
```

## 9. Evidence (test build, `tf_mode ghost`, bots)
`tf_test_ghostrebel` lines; a natural match on cs_italy_cz and de_dust2 with the `ghost-flashguess` / `ghost-attack why=flash-guess` lines and the kills
that followed within 5 s; a reveal-on screenshot sequence of a ghost running in after a burst; real-build smoke run.

## 10. Done when
Self-tests and live checks pass; the natural matches show flash charges; build clean; TACTICAL_FORCE.md updated; L4.1 - L4.5 answered.
