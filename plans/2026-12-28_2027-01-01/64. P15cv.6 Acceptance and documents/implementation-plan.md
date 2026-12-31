# P15cv.6 Acceptance and documents - implementation plan

Approved in advance (standing instruction to run to the end). Branches: `hl` `features/p15cv6-acceptance`; PrimeXT `tf/p15cv6-acceptance` (a bot fix and `TACTICAL_FORCE.md`).

## Changes

1. **Bot finding (task 63 log, a Special Force bot killed a hostage in a Ghost round on cs_office)** - PrimeXT:
   - cause (from `engine-ghost.log` of that run): SF bot 8, the leader of hostage 66, fired a ghost-check shot (MAC-10, accuracy 24 %, cone 4.12 deg, 292 u) at a ghost that was swinging at the hostage 1.2 m from him; the shot hit the hostage at 214 u. The hold-fire margin (`HostageInLine`, `AimConeFor` at 2.0 s on target) used the plain cone, not the cone of the real shot (ghost cut of `AimShot`, 0.3 s on target on the check path). Not crossfire after the shot: a hold-fire margin bug.
   - fix: `tf_bot::GhostSfHoldConeDeg` (`game_shared/bot/tf_bot_ghost.{h,cpp}`), used by `tf_bot_perception::AimConeFor` for a Special Force bot in a Ghost match; `HostageInLine` / `FriendInLine` take `timeOnTarget` (default 2.0), the ghost check path passes 0.3 (`server/bot/tf_bot_perception.{h,cpp}`, `tf_bot_ghost_run.cpp`).
   - self-test: `TestGhostSfHitCut` gets the P15cv.6 hold-cone block (`client/tf_bot_selftest.cpp`): cone >= ghost cone, NaN, and a hostage the plain margin missed that the new margin holds.
2. **TACTICAL_FORCE.md** (same PR): the hostage chapter marks P15ct.3 / H25-H27 / P15cq.3 / P15cq.4 / H30-H33 / P15cq.5 / P15ct.4 / P15cq.7 / HP bar Rebel case / H54 / H55 as replaced and gets a "Hostage rescue after P15cv" section (P15cv.2, .3, .5, .6 parts that tasks 60, 61, 63 did not write).
3. **hl documents:** `CLAUDE.md` and `.claude/agents/{product-owner,architect,developer}.md` (Hostage rescue bullet, Ghost bullet cs_ sentence), `hostage-rescue-p15cv/goal.md` (decisions table H121-H134), replaced notes in the three earlier hostage proposals, `features.md` P15cv done, `evidence.md` / `evidence/`, gitlink bump.

## Tests

Changed existing tests: none. New: the P15cv.6 hold-cone block in `TestGhostSfHitCut`. `tf_bot_selftest` and the other self-tests run in the test build.

## Acceptance runs

A1 cs_office Default, A2 cs_italy Default, A3 cs_office Ghost (+ the real-build smoke on the final merged source); scratch `TF_LOADOUT_DIR`, worktree dist, about 3 rounds, no repeats.

## Database / env vars

None.
