# 63. P15cv.5 Rebel bots hunt the hostages - implementation plan

Task: description.txt and architecture-design.md of this folder (H127, approved 2026-12-31). Built on PrimeXT `tf-base-471` (tasks 59-62 merged). The main session approved this plan in advance
(the human's standing instruction: decide process gates, run to the end); the changes to existing self-tests below follow from H127.

## Adaptations to the merged code (the design was written before 59-62)

- Task 60 already removed the stray-lead trip and the Rebel Use / frag; `HunterPick` (the leader chase) and `RebelProtects` were still there and are removed here, with the ambush walk (`AmbushIndex`,
  `HunterRoute`, `HunterPhaseFor`, `HuntPhase`, `HuntersFor`, `ChooseAmbush`, `HunterAmbushStep`, `escort_routes::AmbushPoint`), `HostageGuardCount`, the old P15cq.9 guard deal (`HostageUpdateOld`) and the leader-chase part of
  `HostageUpdate`. `tf_bot_escort_routes` stays (Special Force uses it). The split still waits for the escort routes (`Ready()`, a second or two) because the zone clusters and the hostage groups come from them.
- The per-bot knowledge lives in a per-slot store in the new `server/bot/tf_bot_hostage_intel.{h,cpp}` (not a `CTfBot` member): same data, `BeginRound` copies the start places once per round.
- `HoldsFireFor( true, * )` is false, so the line-of-fire hold, the side step, `PickClearAimPoint`, the frag and flashbang safety of `tf_bot_grenade_run.cpp` and the ghost knife line hold for no hostage when the shooter is a Rebel;
  the Special Force shooter holds for every hostage, unchanged.

## Changes (PrimeXT fork, branch `tf/p15cv5-rebel-bots-hunt-hostages` from `tf-base-471`)

- `game_shared/bot/tf_bot_hostage.{h,cpp}`: added `RebelGoal`, `RebelGoalIn`, `RebelHunterGoal`, `RebelGoalName`, `RebelShootsHostage`, `IntelView`, `KnownGroups`, constants (`kSfThreatNearU` 15 m, `kSfThreatHitS` 2 s, `kHostageHearU` 20 m,
  `kHostageSeeU` 50 m, `kGoneReachU` 3 m, `kGoneAfterS` 2 s); `HoldsFireFor` changed (Rebel: never); removed the symbols listed above.
- `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`: `GhostHuntsHostage` and `MayStrikeHostage` removed, `HostageHuntMayGo( watchers )` (the group-wait rule only).
- `server/bot/tf_bot_hostage_intel.{h,cpp}` (new): `BeginRound`, `Update` (sight 4 Hz through `tf_bot_perception::SeeCheck`, the gone rule), `NoteSound`, `Count / At / Find / SeenNow / KnownGroups / MarkGone`.
- `server/npc/npc_hostage.cpp`: `CNpcHostage::Say` calls `NoteSound` after the voice emit.
- `server/bot/tf_bot_team.cpp/.h`: the split includes ghost bots, deals hunters over the hostage groups (`TFBOTH split holders=.. hunters=.. zones=.. groups=.. ghosts=..`), drops routes / leader hunting; `HostageHuntGroup`.
- `server/bot/tf_bot_hostage_run.cpp`, `tf_bot.h`, `tf_bot_brain.cpp`: the Rebel branch of `HostageMissionStep` (intel, role, `HunterDecide`), `ChooseKnownGroup`, `HostageShootStep` (any seen hostage), `RebelHostageFire` (top of `RunTask`:
  a holder or hunter shoots a hostage before any other task), `HostageHunterStep` (known group, else toward the rescue zone).
- `server/bot/tf_bot_ghost_run.cpp`: `GhostHostagePick` / `GhostHostageMove` strike any living hostage a ghost hunter sees (sneak approach and `ghost-wait` rule kept).
- `server/bot/tf_bot_perception.cpp`: a Rebel's knife line holds for no hostage. `server/bot/tf_bot_escort_routes.{h,cpp}`: `AmbushPoint` removed.
- Logs: `TFBOTH split`, `hunter`, `holder-goal`, `holder-shot`, `hunt-target`, `hunt-lastknown`, `hunt-noroute`, `intel ... source=seen|heard`, `intel ... gone=1`; `TFBOT ghost-target ... why=hostage-hunt` (existing line, any state).

## Tests (test build)

- `client/tf_bot_selftest.cpp`: new `TestRebelHunterGoal` (sfThreat, hostage seen, leader seen, known reachable, known unreachable, none known, names, constants), `TestRebelShootsHostage` (holder inside / beyond the leash, exact limit,
  threat, nothing seen, hunter, NaN), `TestKnownGroups` (start places grouped, gone ignored, a seen move regroups, invalid ignored, none, cap). Changed: `TestHostageLineOfFire` (Rebel never holds), `TestGhostHostageHunt`
  (the `GhostHuntsHostage` / `MayStrikeHostage` cases removed, `HostageHuntMayGo( watchers )`). Removed with what they pin: `TestAmbushIndex`, the `HunterRoute` / `HunterPhaseFor` / `HuntersFor` / `HunterPick` / `HostageGuardCount` cases.
- `server/bot/tf_bot_hostage_test.cpp` (`tf_test_bot_hostage`): new stages `hunt` + `hunt-move` + `hunt-check` (last known place, never the new place: `lastknown=1 wall=0`), `holdershot` + `holdershot-check` (a hostage escaping alone
  through a holder's area is shot), `huntsf` + `huntsf-check` (every place gone: hunters hunt Special Force); `holdfire-rebel` / `-rebel-sf` now check that a Rebel holds for no hostage. Removed: `hunt-ambush`, `hunt-setup`, `hunt-end`, the old guard stage.
- Existing tests touched: the ones named above, each forced by H127.

## Other

Database: none. Environment variables: none. FGD: no weapon. Version file: untouched. `hl` PR: the gitlink bump, this folder (plan and evidence), the 63 / 64 task folders and the P15cv section of `features.md` copied unchanged from the main checkout,
and a short `evidence.md`. Branches: PrimeXT `tf/p15cv5-rebel-bots-hunt-hostages` -> master, tag `tf-base-472`; `hl` `features/p15cv5-rebel-bots-hunt-hostages` -> main.
