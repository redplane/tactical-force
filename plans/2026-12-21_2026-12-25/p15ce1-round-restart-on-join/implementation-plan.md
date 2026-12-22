# P15ce.1: A second player who joins too late restarts the round: implementation plan

Developer, 2026-12-23. Design APPROVED (Q1.1, Q1.2 as designed), plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce1-round-restart-on-join` from `tf-base-324`; hl branch `features/p15ce1-round-restart-on-join`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/tf_round_rules.{h,cpp}`: `JoinFacts`, `RestartForJoiner`, `kVoidRestartDelay` 3 s.
- `server/gamerules/tf_team_round_mode.{h,cpp}`: `HumansInRound( exceptIndex )`, `VoidRound( joiner )` and the call in `HandleJoiners` (before the joiner is made to wait). One base class, so bomb defuse, team rounds and VIP are all covered. `VoidRound`: phase Ended for 3 s, no winner / score / mission image / kill cam / bot-team experience, `m_round` given back, centre print "Game commencing", every waiting joiner taken in.
- `client/tf_bomb_selftest.cpp`: `TestRestartForJoiner`.
- `TACTICAL_FORCE.md`: round section bullet. No convention change in hl (`CLAUDE.md` untouched).
- No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

`tf_bomb_selftest` `TestRestartForJoiner`: human 25 s / 1 human -> restart; 0 humans in the round -> restart; 2 humans -> no; bot -> no; 19.9 s -> no; 20.0 s -> restart; negative time -> no; not Live -> no; the void delay 3 s.

## Existing tests touched

None.

## Result (2026-12-23)

- `tf_bomb_selftest` 325 passed, 0 failed (`evidence/selftest-engine.log`).
- A. Listen server `de_dust2_cz`, `tf_bot_quota 0`, the host alone, a second client (own instance, `TF_INSTANCE`) joins 34 s into the round: `TFROUND void why=joiner player=2 humans=2 into=34.4 round=1`, then `TFROUND start round=1 players=2 rebels=1` 3 s later (same round number); both players alive in the next rounds (`evidence/A-*`, screenshots of host and client).
- B. Same with `tf_bot_quota_mode fill`, quota 4 (host + 3 bots): the second human voids the round (`humans=2`, `TFROUND start round=1 players=5`); a third human who joins 43 s into the new round does not: `TFROUND late-join player=6 into=42.9 spawn=0 (waits for the next round)`, no void; he plays from the next round (`evidence/B-fill-*`).
- C. VIP map `as_oilrig`: the same void and restart (`evidence/C-vip-*`).
- Observation: during the 3 s of the void the client's round number reads 0 when the very first round is voided (`m_round` is given back before `SendRound`); only the "Game commencing" print is shown then.
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
