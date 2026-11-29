# P12w - FAMAS burst counts every round for the sustained-fire accuracy

## Human request (verbatim)

"burst of famas counted as 3 shots, the accuracy of famas should be 70% min as default"

No product-owner description or architect design exists (the human: "I only care about the final result, so keep working"; the launcher authorised skipping both stages). Follow-up of P12u.

## Decisions

- Each round of a FAMAS burst is a shot for the sustained-fire accuracy: 3 drops of 1 point (3 % per full burst at the defaults). `CBaseWeaponContext::BurstRoundSpread` (called only for a round that is actually fired: an empty magazine ends the burst before `FireBurstRound`) now calls `tf_accuracy::NoteSustainedShot`; the first round already dropped through `ConsumeShotSpread`. A burst cut short by the magazine costs only the rounds fired. The later rounds keep the first round's cone (P12o, unchanged); only the accuracy state changes.
- FAMAS minimum accuracy: it has no override (`famas_g2.cpp` never calls `SetSustainedAccuracy`), so it is the default 70 / drop 1 / stable 1.5 s. A test now pins this.
- M3: unchanged, one drop per pull (a multi-pellet shotgun pull is one shot).
- The 0.3 s recovery hold (`kRecoveryHold`) is kept: a burst takes about 0.1 s, so the hold does not get in the way.
- Prediction needs nothing new: `BurstRoundSpread` runs in the shared context on both sides and the state is already networked.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12w-famas-burst-accuracy` from `tf-base-46`, tag `tf-base-47`: `game_shared/weapon_context.cpp` (the drop in `BurstRoundSpread`), `game_shared/weapons/tf_accuracy.h` and `TACTICAL_FORCE.md` (wording), `client/tf_trigger_selftest.cpp` (tests).
`hl`, branch `features/p12w-famas-burst-accuracy`: gitlink -> `tf-base-47`; the P12u rule bullet in `CLAUDE.md`, `.claude/agents/developer.md` and `.claude/agents/architect.md` now says every round a burst fires counts (a FAMAS burst of 3 is 3 drops) and a multi-pellet shotgun pull is one shot; this folder. The P12u plan's wording "a burst costs one drop" is superseded by this plan (the P12u plan is history and was not edited).

No FGD change (no new weapon). No database. No new environment variables.

## Test cases (`tf_trigger_selftest`, 300 = 297 + 3)

- full burst: 3 rounds fired, accuracy 100 -> 97 (the P12u expectation 99 is replaced);
- burst cut short: 2 rounds in the magazine, 2 rounds fired, 100 -> 98;
- FAMAS context has the defaults (70 / 1 / 1.5);
- Semi shot: one drop (99).

## Existing tests touched

One expectation, authorised by the human's instruction: `tf_trigger_selftest` `TestSustainedContext` FAMAS check "a three-round burst is one trigger pull: one drop of 1 point" (expected 99) is now "a three-round burst is three shots" (expected 97). Nothing else changed.
