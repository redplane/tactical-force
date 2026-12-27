# P15cn.1: Team stage in the end-of-match vote: implementation plan

- **Task:** `1. P15cn.1 Team stage in the end-of-match vote` (F1). Design: `architecture-design.md` (followed as written).
- **Approval:** the human (2026-12-28, "I care about the final result") approved the architect's blocking questions: (1) the three
  `tf_map_vote_selftest` assertions move from stage byte 7 to stage byte 8 and the `tf_test_mapvote timeline` walk skips `Stage::Team` with the
  same expected results; (2) the 60 s voter reservation stays (task 2). The plan is not held for approval; implementation follows at once.
- **Branches / PRs:** fork `redplane/PrimeXT` `tf/p15cn1-team-vote-stage` from `tf-base-392` -> PR into `master`, merge, tag `tf-base-393`;
  `hl` `features/p15cn1-team-vote-stage` from `main`: bumps `game/primext` to `tf-base-393` and adds this task's plan files.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_map_vote.{h,cpp}` | `Stage::Team = 7`, `kTeamSeconds`, `Timeline::teamEnd`, 4-argument `MakeTimeline`, `StageAt`, `CloseStage`, `SkipStage`, `Order`, `KnownStage`, `StageName`, `IsVoteStage`, `IsScreenStage`, `TeamContext` / `ParseTeamContext`, `WithYourTeam` / `SplitYourTeam` |
| `game_shared/tf_team_vote.{h,cpp}` (new) | `Pick`, `Voter`, `StageApplies`, `OptionLabel`, `TeamLabel`, `IsTeamLabel`, `PickFromOption`, `PickLogName`, `IsVote` |
| `server/tf_map_vote_server.{h,cpp}` | `EnterTeam`, `FinishTeam`, walk recomputes the stage per step, `EarlyIndex`, picks with order, Show screen (`EnterShow`, `YourTeamLabel` hook), logs, dev sub-commands `vote_as`, `your_team`, `check team`, `timeline` (4 walks), `status` |
| `client/tf_map_vote_client.cpp` | `IsScreenStage` |
| `menu/tf_vote_menu.cpp` | Team stage layout and text, Show team line, `IsVoteStage` / `IsScreenStage` |
| `client/tf_map_vote_selftest.cpp` | new `TestTeamTimeline`, `TestTeamWire`, `TestYourTeam`, `TestScreenStages`; the three approved assertion changes |
| `client/tf_team_vote_selftest.cpp` (new), `client/hud_spread_debug.cpp` | command `tf_team_vote_selftest` (`TestStageApplies`, `TestLabels`) |
| `CMakeLists.txt` (menu), `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `game_shared/tf_team_vote.cpp`; client adds the self-test |
| `TACTICAL_FORCE.md` | "End-of-match vote": the Team stage |

No weapon, FGD, catalogue, back-weapon or ground-row change (not a weapon task). No database, no new environment variable, no `tf_version.h` change.

## Test cases

- `tf_map_vote_selftest` (client, test build): timeline with team only / team + weather, `StageAt` windows, 2- and 3-argument overloads without a Team
  window, `SkipStage` (Team with and without weather, empty window no-op, Weather, Map / Play / Show no-ops), `CloseStage` of Team / Map / Play / Weather,
  stage value / name / `KnownStage` / `Order` / `MaxOptionsFor`, wire (Team round trip, N = 7 refused, Show context with the team suffix, state text stage 7),
  `WithYourTeam` / `SplitYourTeam` (empty, null, each label, unknown label, `^` in a map name), `TeamContext` / `ParseTeamContext`, `IsVoteStage` / `IsScreenStage`.
- `tf_team_vote_selftest` (new): `StageApplies` for Default (de_, cs_, as_, fy_, aim_), TDM, Ghost, FFA, classic, Zombie, es_, single-player; labels, picks, log names, `IsVote`.
- `tf_test_mapvote timeline` (server): four walks (no extra, weather, team, team + weather) with their order strings and `showEnd` 129 / 139 / 139 / 149.
- Evidence runs (test build, listen server + second client + bots): see the PR.

## Existing tests touched (approved by the human 2026-12-28)

1. `TestWeatherTimeline`: `!KnownStage( 7 )` -> `KnownStage( 7 ) && !KnownStage( 8 )`.
2. `TestWeatherWire`: refused stage byte 7 -> 8 (case name "(77, 8)").
3. `TestWeatherWire`: `"1 7 3 0 0"` -> `"1 8 3 0 0"` (case name "stage 8 refused").
4. `tf_test_mapvote timeline`: the walk skips `Stage::Team` when there is no Team window; expected strings and `showEnd` unchanged.

## Database impact / environment variables

None.

## Result (implemented 2026-12-28)

- Fork PR [redplane/PrimeXT#403](https://github.com/redplane/PrimeXT/pull/403) (the stage, merged) and follow-up [#404](https://github.com/redplane/PrimeXT/pull/404): master had gained the hostage
  rescue mode (P15cm.1, `cs_` maps) while this task was open, and `tf_team_vote::StageApplies` did not list it. It is now `HasTeams( mode ) && mode != Zombie`, so every team mode applies
  (found by `tf_team_vote_selftest` on the merged master; new test case). Tag `tf-base-403`.
- Evidence: `evidence.md` and `evidence/` (screenshots, `TFVOTE` log excerpts).
- Proposed wording that needs the human's eye (all on the Team screen, in `menu/tf_vote_menu.cpp`): title "Vote: your team", context "Your team on <map> (<game play>)", Random tile
  line "Placed on the smaller team", Ghost lines "Invisible, hunted" (first tile) and "Hunts the ghosts" (Special Force), winning-choices line "Your team: <label>".
