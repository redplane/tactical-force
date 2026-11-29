# P12y - FAMAS Burst mode: 4 % accuracy per round

## Human request (verbatim)

"Increase loosing by 4% per burst shot (3 bullets)"

No product-owner description or architect design exists (the human: "I only care about the final result, so keep working"). Follow-up of P12u, P12w and P12x.

## Interpretation (the launcher's reading)

- Each round fired in Burst mode costs 4 points: rounds are fired at 100, 96, 92 and a full burst costs 12. "Increase" (the burst cost 6 in P12x) means the 4 applies per round, not per whole burst.
- A cut-short burst costs 4 per round actually fired.
- Semi and Full-Auto stay at 2 per round. Min 70, stable time 1.5 s and the 0.3 s recovery hold are unchanged.

## Design (a per-mode drop, no FAMAS special case in shared code)

- `tf_accuracy::Sustained` gets a `burstDrop` field (the drop per round fired in Burst trigger mode; `MakeSustained( min, drop, stable, burstDrop = -1 )`: -1 means the same as `drop`, so every weapon but the FAMAS is unchanged: default row, USP, AWP, AR-10 (burstDrop = 5, never used: it has no Burst mode)).
- `CBaseWeaponContext` gets the property `m_flAccuracyBurstDrop` (default = the default drop), the optional 4th argument of `SetSustainedAccuracy`, and `GetSustainedActive()`: `GetSustained()` with `drop = burstDrop` while the trigger mode is Burst. `ConsumeShotSpread` and `BurstRoundSpread` use it. Nothing in shared code names the FAMAS.
- The FAMAS sets it in its constructor from `FAMASG2_ACCURACY_BURST_DROP` (4) and has the same value in its `tf_accuracy::SustainedFor` row (the HUD, `cl_lw 0`); a test checks the registry and the context agree (FAMAS, AR-10 and USP).
- The spread inside a burst follows from P12x (round k is fired with the accuracy left by the previous round): the spread of the later rounds now widens by 0.004 per round (4 points x 0.10) instead of 0.002. The extra spread stays capped by the 70 % minimum (0.03).

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12y-famas-burst-drop-4` from `tf-base-48`, tag `tf-base-49`: `game_shared/weapons/tf_accuracy.{h,cpp}`, `game_shared/weapon_context.{h,cpp}`, `game_shared/weapons/famas_g2.{h,cpp}`, `TACTICAL_FORCE.md`, `client/tf_trigger_selftest.cpp`, `client/tf_accuracy_selftest.cpp`.
`hl`, branch `features/p12y-famas-burst-drop-4`: gitlink -> `tf-base-49`; the rule bullet in `CLAUDE.md`, `.claude/agents/developer.md`, `.claude/agents/architect.md` (names the 4 % Burst round and the `burstDrop` field); this folder.
No FGD change, no database, no new environment variables, no new networking (the drop is configuration, not state).

## Test cases (accuracy 262 = 260 + 2, trigger 304 = 303 + 1)

- `MakeSustained` burstDrop: follows `drop` when not given, own value when given, clamped to 100; the default row has burstDrop = drop; a normal (2) then a burst (4) shot -> 94.
- FAMAS context: full burst 100 -> 88; drop 2 and burst drop 4, min 70, stable 1.5; cut short after 2 rounds 100 -> 92; after 1 round 100 -> 96; Semi 100 -> 98 (unchanged); NEW Full-Auto: one round 98 and every round of a held trigger 2 points; spread of round 3 > round 2 > round 1 by +0.004 each and the accuracy ends at 88; the cap over 30 bursts (accuracy never below 70, term at most 0.03).
- The registry equals the context for `burstDrop` (FAMAS 4, AR-10 5, USP 1).

## Existing tests touched

Authorised by the human's instruction, the P12x expectations in `TestSustainedContext`: full burst 94 -> 88; the FAMAS property check (adds burst drop 4); cut short after 2 rounds 96 -> 92; cut short after 1 round 98 -> 96; the round-spread check (+0.002 -> +0.004, ends 94 -> 88); the registry check gained `burstDrop`. The Semi check (98) is unchanged.
One fix of my own earlier tests (P12u `TestSustained` in `tf_accuracy_selftest.cpp`): its `State x;` locals were left uninitialised apart from `sustained` (so `age` was stack garbage and passed only by luck; adding a field to `Sustained` shifted the stack and exposed it). They are now `State x = State();`. No expectation changed.

## Database / environment

None.
