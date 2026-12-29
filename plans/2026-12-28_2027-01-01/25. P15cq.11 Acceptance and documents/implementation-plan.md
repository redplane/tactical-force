# P15cq.11: Acceptance and documents: implementation plan

Approved by the human with the whole P15cq series ("go ahead, I only care about the final result"); implemented without a second stop.
Multiplayer only (H3). Depends on P15cq.1 to P15cq.10 (all merged; `game/primext` = `tf-base-432` at the start).

## Changes

hl (`features/p15cq11-acceptance`, base `main`):

- `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md`: the "Hostage rescue (P15cm ...)" bullet rewritten as one coherent text that states the
  P15cq rules H54-H80 (weapon rules, control states and the Rebel's Use, punishments and the last-hostage result, per-trait models, crouch, Lost and zone run,
  minimap, kill cam, Rebel defence and hunters, route split); the four copies are byte-identical.
- `plans/2026-12-28_2027-01-01/architecture.md`: `hostage-rescue-p15cq/architecture.md` merged in (a section "Hostage rescue second pass (P15cq)"); the human's main
  checkout has uncommitted P15cp edits to the same file (merge needed on his side).
- `plans/2026-12-28_2027-01-01/25. P15cq.11 Acceptance and documents/{implementation-plan.md, evidence.md, evidence/}`: the evidence (logs, small screenshots; the clips stay in the git-ignored `.tools`).
- the `game/primext` gitlink bump (the fork tag below).

Fork `redplane/PrimeXT` (`tf/p15cq11-acceptance-fixes`, from `tf-base-432`, PR #434, tag `tf-base-433`), because the acceptance found fixes: (1) the punished human's centre text never reached the screen (`tf_hostage_server::TellTick`, `CHostageMode::OnRoundTick`: sent 1 s after the respawn); (2) gap 6, the in-place rule below; (3) test-build stages for gap 5 (`leash-far / leash-near / leash-check`, a meaningful `holdfire-rebel-check`, `tf_dev_bot_pause <0|1> [sf|rebel]`):

- `game_shared/bot/tf_bot_flank.{h,cpp}`: `BotInPlace( sinceHoldSeen, flat2D, dz )` (pure) and the constants `kHoldSeenWindow` 1.5 s, `kInPlaceRadius` 8 m, `kInPlaceHeight` 80 u.
- `server/bot/tf_bot_flank_run.cpp`: a route group counts as in place when every living bot was seen holding in the last 1.5 s **or stands within 8 m of the
  group's hold spot** (a fight on the way or at the hold stops the walk that notes the hold; before, one fighting bot kept the whole group "not in place").
- `client/tf_bot_selftest.cpp`: new `TestBotInPlace` (no existing test changes).
- `game/primext/TACTICAL_FORCE.md`: the "Hostage rescue on cs_ maps" section read through as one whole and an acceptance paragraph with the open points: contradictions removed (H34, the H48 grenade ban, H23 "stays", "no hostage on the minimap"), the in-place rule and the acceptance summary added.

Also in the fork if the runs show a real defect elsewhere (none planned).

## Acceptance runs (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, own dist `D:\big-projects\hl-p15cq11\dist\x64`)

| Run | What |
|---|---|
| S | every self-test: `tf_hostage_selftest`, `tf_bot_selftest`, `tf_killcam_selftest`, `tf_minimap_selftest`, `tf_navmesh_selftest` (`TestNavSourcePriority`), `tf_loadout_selftest`, `tf_team_vote_selftest` |
| A4 | the `tf_test_hostage` stage set (each stage on a fresh round: `mem-end` between stages), `tf_test_bot_hostage` (guard, leash, holdfire, hunters, strays), `tf_test_bot_flank check`, `tf_test_killcam hostages`, the radar stages; the stage flakes (`home-track`) watched |
| A1, A2 | natural 5 v 5 rounds, Default, `cs_office` and `cs_italy`, `TFHOSTAGE` / `TFBOTH` / `TFBOTFLANK` logs, before / after the gap-6 fix |
| A3 | the same, Ghost (`tf_mode ghost`) on `cs_office` and `cs_italy` |
| A5 | the five `DecideHostage` cases and the punishments seen in the log (`mem-punish-*`, `mem-lastkill-*`, `tf_test_hostage punish`) in Default and in Ghost |
| A6 | single-player `cs_office`: hostages and zones removed |
| A7 | the real build: `build-game.bat x64`, `smoke-map.bat` on `cs_office` and `cs_italy`, a 5 v 5 round on `cs_italy`, `logcheck --quiet` |
| shots, clips | the punishment centre text within 5 s, kill cam (personal and final) with hostages on the final tree, the zone run, cover in a fight, the coward scatter, the minimap icon per team; clips (`make-clip.py`): follow and crouch, Rebel defence, the route split, a zone run, the minimap, the kill cam |

## Test cases

No new self-test file; `TestBotInPlace` (client `tf_bot_selftest.cpp`): seen holding within 1.5 s; seen longer ago and far; within 8 m / 8 m + 1 u; within 80 u of the hold height,
81 u; never seen (negative time) uses the distance only; no distance known. Existing tests touched: none.

## Database / environment

No schema change, no new environment variable (the import variables `TF_HOSTAGE_EP1_DIR`, `TF_HOSTAGE_CSO_DIR` are documented in P15cq.2).

## Branch / PR plan

Fork: `tf/p15cq11-acceptance-fixes` from `tf-base-432` -> PR #434 into the fork's `master`, merged, tag `tf-base-433` (done). hl: `features/p15cq11-acceptance` from `main`, PR with the gitlink bump, the documents
and the evidence; merged on the latest main once the runs pass.
