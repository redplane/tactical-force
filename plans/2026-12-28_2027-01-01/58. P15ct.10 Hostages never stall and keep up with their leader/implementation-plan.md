# P15ct.10 Hostages never stall and keep up with their leader - implementation plan

Approved by the human ("I only care about the final result", no approval gates): implemented in one go. PrimeXT branch `tf/p15ct10-hostage-stall` from `tf-base-466`; `hl` branch `features/p15ct10-hostage-never-stall`.

## Root cause of the stall (found by `tf_test_hostage lead put -381 -1076 -152 26|33`, deterministic)

The stuck ladder (H102, `CNpcHostage::ServiceStrict`) is one-shot. It logs `slide` (1 s), `graph-ahead` (2 s), `hop` (3 s) and then, because `m_recoverLogged` stays at the last rung and `m_progressAt` is not reset after a hop that did nothing, it never does anything again. The hop (`HopToward`) only works when the rescuer is within 60 u of the hostage's floor height; a hostage 25 m behind on another floor gets no hop at all. The hostage stood on a shelf beside the ledge the rescuer's trail steps off (a 78 u drop); its `m_trailIdx` pointed at the landing 173 u away, past the 3 m trail reach, so the mode stayed `graph`; the route walk started off the graph (`TFNPC stuck link -1 -> 114, re-planning`, every second, for ever). Baseline: 2 of 3 runs of the `put ... 33` stage stand to the end (150 s).

## The lag statistic of task 44 was wrong

`NoteTrail` took the trail point nearest the hostage from the start of the 512-point ring. A rescuer who walks the same stretch twice (a turn-back, a long tour) made the nearest point an old pass: the lag became the length of the loop (up to 260 m, and the histogram's ceiling 16.00 m is the p95 of most follows). The same number is `TrailLag()`, which a leader reads. Fixed (the point it heads for, `m_trailIdx`). Before / after numbers use the `TFHOSTAGE trail` lines (the excess of `ServiceStrict`, which was always right), computed the same way for both.

## Changes (PrimeXT `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_hostage_follow.{h,cpp}` | pure rules of the last rung: `RejoinEligible`, `RejoinReach` (6 m, 12 m from the third round), `RejoinBanned`, constants `kRejoin*` (`kRejoinBack` 3: never back along the trail), `kForceTrailFor` |
| `server/npc/npc_hostage.{h,cpp}` | the ladder runs in rounds of 3 s that never end (`m_stuckRound`): round 0 is the old ladder (a rejoin first in the graph mode, the hop else a rejoin), later rounds only try `TryRejoin` (the farthest-along trail point within 6 m / 12 m that a straight walk, a leap included, reaches); a rejoin forces the trail walk until its point is passed (4 s at most); `shouldMove` ignores a hostage within the tolerance of its place; `NoteTrail` lag from the point it heads for; `rejoin:N` in `follow-stats`; `TFHOSTAGE rejoin`, `TFHOSTAGE stuckprobe` (debug level 1); the stray `@NL@` of the `trail-leap` log line |
| `server/tf_hostage_test.cpp` (test build) | `tf_test_hostage lead put <x> <y> <z> <waypoint>`, the "longest still behind its place" measure (limit 6 s for the `put` variant), the leader of `lead` walks on toward the zone's middle when nobody is rescued 5 s after the route |
| `client/tf_hostage_selftest.cpp` | new `TestFollowRejoin` (no existing test edited) |
| `TACTICAL_FORCE.md` | "P15ct.10" section |

`hl`: `game/primext` gitlink, `CLAUDE.md` and the three `.claude/agents` wiring blocks (the ladder sentence), this folder.

## Tried and dropped (natural 5 v 5 rounds, no gain or worse)

A bot leader that paces by the followers' excess (walk from 2 m, stand up to 3 s from 5 m, give up a useless pace); a step round a body at the slide rung; a nearest-first second phase of the rejoin with no shortcuts; a rejoin that may go back 200 points; later ladder rounds that repeat the graph 3 m on and the hop. In the crowds round the hostages at the start of a round they made every hostage churn (276 rejoins in one run, lag p95 31 m). Natural rounds vary a lot from run to run (the same code: lag p95 median 1.2 to 5.8 m on cs_assault), so only a change that is large against that spread counts.

## Rules changed (everything else of H1-H114 and CLAUDE.md stays)

- H102 (stuck ladder): "slide 1 s, graph to a point 3 m on to 3 s, then the hop" becomes rounds of 3 s that never end; round 0 is the old ladder with a rejoin added (graph mode at 2 s, no hop at 3 s), later rounds only try the rejoin; still no teleport (H99).
- The lag statistic of `follow-stats` (and `TrailLag`): the point it heads for instead of the nearest point of the whole ring (a bug fix, not a rule).

## Tests

- `tf_hostage_selftest`: `TestFollowRejoin`.
- Stages: `tf_test_hostage lead put -381 -1076 -152 26|33` on cs_italy (AC1), `lead` on cs_office, cs_italy, cs_siege, the strict-* stages and the hostage stage list on cs_office, cs_italy, cs_siege against the known-failure list.
- Natural 5 v 5 rounds before (tf-base-466 + the test-only change) and after on cs_office, cs_italy, cs_assault, cs_siege (method of task 44), real-build smoke.

## Existing tests touched

None edited. The `lead` stage prints one more field, walks the leader on toward the zone's middle when nobody is rescued 5 s after its route (a stage aid: the zone box can be smaller than the file) and fails a `put` run when the hostage stood still more than 6 s behind its place (new variant only).

## Database, environment variables

None.
