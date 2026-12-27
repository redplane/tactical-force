# P15cn.2: Team placement and auto-balance: implementation plan

- **Task:** `2. P15cn.2 Team placement and auto-balance` (F2). Design: `architecture-design.md`, followed with the deviations below.
- **Approval:** the human (2026-12-28, "I care about the final result") approved the 60 s voter reservation and said not to stop for plan approval; implementation follows at once.
- **Branches / PRs:** fork `redplane/PrimeXT` `tf/p15cn2-team-balance` from `tf-base-403` (the newest tag) -> PR into `master`, merge, tag `tf-base-404` (or the next free number);
  `hl` `features/p15cn2-team-balance` from `main`: bumps `game/primext` and adds only this task's plan and evidence files.
- **Deviation from the design (found by the first evidence run):** the design keys a plan entry by slot and engine user id. On this engine the user id does **not** survive the level change
  (the host's id went 1 -> 4: every client is reconnected and gets a new id), so no returning human ever matched. The key is now the slot and the engine auth id (`tf_team_vote_server::IdentityOf`,
  `pfnGetPlayerAuthId`: `ID_LOOPBACK` for the listen host, a per-installation hash for a client); a name is not used (the engine renames a client whose name is taken, and two players are both
  called "Player" by default). `Voter`, `Placement` and `Entry` carry that `id`. A reconnecting client from the same installation in the same slot is the same human; a stranger in a vacated slot is a late joiner.
- **Deviation (leavers):** a human who left between the Team close and the level change is left out of the plan (his place is not reserved).
- **Deviation (types):** `tf_team_vote::FromBotTeamArg` takes the `tf_bot::TeamArg` number as an `int` (the header is compiled into the menu DLL, which does not see the bot headers),
  and `Decide` repeats the one-line `tf_teams::AutoAssign` rule (the menu DLL does not link `tf_teams.cpp`); the self-test compares the two so they cannot drift.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_team_vote.{h,cpp}` | `BotForce`, `Why`, `Placement`, `Decision`, `Decide`, `Balanced`, `kReserveSeconds`, `Reserving`, `FromBotTeamArg`, `WhyLogName`, `AssignWhy` |
| `server/tf_team_vote_server.{h,cpp}` (new) | `Plan`, `Entry`, `Commit`, `BeginMap`, `PlannedTeam`, `AddReserved`, `OnDisconnect`, `Frame`, test-build `tf_test_teamvote` |
| `server/tf_map_vote_server.{h,cpp}` | `DecideTeams` at the Team close (logs `TFTEAMVOTE decide` / `place`), `YourTeamLabel` returns the placement, `Outcome::teamPlan` |
| `server/gamerules/multiplay_gamerules.cpp` | `Commit` before `ChangeLevel`; `Frame()` in `Think` |
| `server/gamerules/gamerules.cpp` | `BeginMap` in `InstallGameRules` |
| `server/gamerules/tf_team_mode.cpp` | `AssignTeam` plan branch; `CountTeams` reservation |
| `server/client.cpp`, `server/game.cpp`, `server/CMakeLists.txt` | disconnect hook, dev command registration, new source |
| `client/tf_team_vote_selftest.cpp` | `TestDecideKeepsVotes`, `TestDecideMovesLatest`, `TestDecideForcedBots`, `TestDecideNonVoters`, `TestBalanced`, `TestReservation` |
| `TACTICAL_FORCE.md` | "End-of-match vote": placement, balance, handoff, reservation, logs |

Not a weapon task: no FGD, catalogue, back-weapon or ground-row change. No database, no environment variable, no `tf_version.h` change. The menu and client UI are unchanged (the P15cn.1 Show screen
already prints "Your team: X" when the server sends a label).

## Test cases

- `tf_team_vote_selftest` (client, test build), new cases: 4 Rebel voters + 4 bots -> 4 v 4 nobody moved; mixed voters + non-voter + bot; output order; 6 Rebel voters + 2 bots -> the 2 latest moved;
  3 voters -> 2 v 1; 2 voters -> 1 v 1; 5 voters -> 3 v 2; equal order -> higher slot; order beats slot; only the bigger team moves; forced Rebel / forced SF bots (moved, `unbalanced`);
  non-voters (why random, never moved, same seed same result, a tie reaches both teams over 64 seeds, never unbalance); no humans; nobody; the bot placement equals `tf_teams::AutoAssign`;
  `Balanced`; `Reserving` 0 / 59.9 / 60 / 600, `kReserveSeconds == tf_bot::kReturnWindow`, `FromBotTeamArg`, `WhyLogName`, `AssignWhy`.
- `tf_test_teamvote` (server, test build): `status`, `check slot team why`, `counts`, `balance`, `plan_fake`.
- Evidence runs (test build, listen server + second client + bots): see `evidence.md`.

## Existing tests touched

None.

## Database impact / environment variables

None.

## Result (implemented 2026-12-28)

- Fork PR [redplane/PrimeXT#407](https://github.com/redplane/PrimeXT/pull/407) (merged; master had gained P15co chat while the task was open, merged in, `server/CMakeLists.txt` and `multiplay_gamerules.cpp` include lines kept from both sides, test build and self-tests rerun clean). Tag `tf-base-406`.
- Evidence: `evidence.md` and `evidence/` (screenshots, `TFTEAMVOTE` log excerpts). The "Your team: X" lines in the screenshots are set by the real placement, not by the dev command.
- No FGD, catalogue or asset change; no existing test changed.
