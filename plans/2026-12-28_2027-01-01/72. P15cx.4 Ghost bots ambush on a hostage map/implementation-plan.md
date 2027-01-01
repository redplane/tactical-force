# 72. P15cx.4 Ghost bots ambush on a hostage map, a near hostage first - implementation plan

Pre-approved by the human ("Do it, I care about the final result", 2027-01-01): implemented without a stop for approval. Decisions H142, H143, H157, H158 (`hostage-rescue-p15cx/proposal.md`).

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15cx4-ghost-ambush` from `tf-base-480` (fetch and rebase first), PR into `master`, tag the next free `tf-base-N`.
- `hl`: branch `features/p15cx4-ghost-ambush` from `main`: this task folder (description and design from the main checkout unchanged, plan, evidence), the `game/primext` gitlink bump.

## Changes (PrimeXT)

- Pure rules `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`: `HostageIsNear`, `GhostFirstTarget`, `NearHostageMayGo`, `HostageDash`, `GhostRouteSpotScore` and the constants `kNearHostageM` (10), `kNearHostageKeepM` (12), `kNearHostageRouteM` (15), `kHostageDashM` (3), `kGhostKeepAwayM` (15).
- `server/bot/tf_bot_team.{h,cpp}`: in a Ghost match (and without `tf_dev_rebel_split 1`) the Rebel bots are the ghosts and take the task-71 ambush split: ghosts get escort routes only (no approach routes), a ghost with no spot is `ghostFree` (never a hunter), the zone alarm board runs for ghosts (raise and answer), the per-round counters and the `TFGHOST at30` / `hostage-stats` logs.
- `server/bot/tf_bot_ghost_ambush.cpp`: a ghost on a hostage map holds its route spot (`spotRoute`: no 45 s repick), a ghost with none uses the no-mission board spots, now kept 15 m from every hostage start; an alarm answerer leaves its spot walk to the hold-zone task.
- `server/bot/tf_bot_ghost_run.cpp`, `tf_bot.h`: `GhostNearHostagePick` (H157: 10 m, clear line, 15 m route, one route search per 0.5 s, no view cone, kept up to 12 m) and its gate in the step (only a throw holds it; the flee state does, logged), the pace by `HostageDash`, the counters; the P15cv.5 pick stays for `tf_dev_rebel_split 1`.
- `server/bot/tf_bot_hostage_run.cpp`: a ghost also waits for the split (no roam before it).
- Test build: stage `tf_test_ghostrebel ... hostage far|sfnear` (hostage out of reach, a Special Force player 2 m from the ghost); the `hostage` stages `last|held|escort` now expect H157 (the hostage is struck first).

## Tests

- `tf_bot_selftest` (client): `TestHostageIsNear`, `TestGhostFirstTarget`, `TestNearHostageMayGo`, `TestHostageDash`, `TestGhostRouteSpotScore`.
- Live stages and natural Ghost rounds on cs_italy_cz, cs_italy, cs_office: see `evidence.md`.

## Existing tests touched

None changed in the self-test. The ghost-hostage live stages (`hostage escort` expected "never hunted" before) change their expectation to H157 (approved by the human with the section 6 list).

## Database / environment

None. FGD: no weapon is added.
