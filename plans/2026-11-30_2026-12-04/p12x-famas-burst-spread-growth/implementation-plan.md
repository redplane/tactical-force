# P12x - FAMAS: 2 % accuracy per shot and a burst that spreads out

## Human request (verbatim)

"I still see burst of famas is too strong, I want the accuracy be dropped after shots (by 2% per shot, not per bullet)"

No product-owner description or architect design exists (the human: "I only care about the final result, so keep working"). Follow-up of P12u and P12w.

## Interpretation (the launcher's reading, confirmed against the code)

1. FAMAS-only drop override: 2 points per shot, a shot being a round the FAMAS fires. A full burst costs 6, a Semi or Full-Auto shot 2. Min accuracy 70 and stable time 1.5 s stay the defaults. Done in the constructor (`FAMASG2_ACCURACY_DROP`) and in the `tf_accuracy::SustainedFor` row used by the HUD; the self-test checks both agree.
2. "Too strong" = the burst stayed one tight group: P12w kept the first round's cone for rounds 2 and 3. Now each later round is fired with the accuracy left by the previous round: 100, 98, 96. `m_flBurstSpread` (networked in `m_fNextAimBonus`) now holds the first round's spread WITHOUT its sustained term, and `BurstRoundSpread` returns that plus the sustained term of the current accuracy, then drops. The Rifle shots-fired counter, the kick and the base cone still belong to the first round (P12o behaviour unchanged). The code fitted this reading, so nothing needed to stop for.
3. "Not per bullet": one drop per round fired, never multiplied by anything. A cut-short burst costs only the rounds fired (`BurstRoundSpread` is only reached for a round that is fired). The M3 pull stays one shot.
- Cone cap: the accuracy never goes below the 70 % minimum, so the sustained term never exceeds 0.10 x 0.30 = 0.03 (a test checks it over 30 bursts).
- The 0.3 s recovery hold is kept; it does not affect a burst (about 0.1 s).
- Prediction: `BurstRoundSpread` runs in the shared context on both sides and uses the networked state only; client and server logged identical values (E2).

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12x-famas-burst-spread-growth` from `tf-base-47`, tag `tf-base-48`: `game_shared/weapon_context.{h,cpp}` (burst spread, per-round log line `TFSPREAD ... burst-round spread= sust=`), `game_shared/weapons/famas_g2.{h,cpp}` (constants and override), `game_shared/weapons/tf_accuracy.{h,cpp}` (registry row, comment), `TACTICAL_FORCE.md` (FAMAS in the property table), `client/tf_trigger_selftest.cpp`.
`hl`, branch `features/p12x-famas-burst-spread-growth`: gitlink -> `tf-base-48`; the rule bullet in `CLAUDE.md`, `.claude/agents/developer.md` and `.claude/agents/architect.md` (names the FAMAS 2 % override and the wider burst); this folder.

No FGD change, no database, no new environment variables.

## Test cases (`tf_trigger_selftest` 303 = 300 + 3)

- full burst: 100 -> 94; cut short by a 2-round magazine: 100 -> 96; cut short after 1 round: 100 -> 98; Semi shot: 100 -> 98;
- FAMAS context: drop 2, min 70, stable 1.5; the registry row equals the context (drop 2, min 70);
- the spread of round 3 > round 2 > round 1 (+0.002 per round = 2 points x 0.10), accuracy ends at 94;
- the extra spread inside a burst is capped by the 70 % minimum over 30 bursts (accuracy never below 70, term at most 0.03).

## Existing tests touched

Authorised by the human's instruction, the P12w expectations (all in `TestSustainedContext`): the FAMAS full burst 97 -> 94; the FAMAS "no override, defaults 1" check -> "the one override is the drop, 2"; the cut-short burst (2 rounds fired) 98 -> 96; the Semi shot 99 -> 98; and the registry-equals-context check gained the FAMAS values. The launcher's note said the cut-short burst should read 100 -> 98: that is the case of a burst cut after one round, which is now its own check; the 2-round case costs 4 by the same rule.

## Database / environment

None.
