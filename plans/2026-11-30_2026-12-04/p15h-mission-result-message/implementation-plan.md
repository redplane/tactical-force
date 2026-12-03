# P15h — Mission-result image at round end: implementation plan

Task folder: `plans/2026-11-30_2026-12-04/p15h-mission-result-message/`. Design: `architecture-design.md` (READY, M1 to M7). Authority: the main session approves this plan
for the human; it follows the approved design, so it is pre-approved. Base: fork master `ed408d3d` (tag `tf-base-119`, P15f merged); P15g runs in parallel from the same base
(whoever merges second merges fork master in, re-runs the tests and takes the next free tag, checked with `git ls-remote --tags` right before tagging).

## Branches

- Fork `redplane/PrimeXT`: `tf/p15h-mission-result-message` from `tf-base-119` -> PR into `master`, merge, tag.
- `hl`: `features/p15h-mission-result-message` from `main` -> PR (plan, evidence notes, import script, gitlink bump).

## Changes (fork)

| File | Change |
|---|---|
| `game_shared/tf_mission_result.{h,cpp}` (new) | the pure rules: `Result`, `kHoldSeconds` (5 s), `ResultFor( myTeam, winner )`, `Visible( seconds )`, `Place( w, h )` (design 7). Added to `server/CMakeLists.txt` and `client/CMakeLists.txt`. |
| `game_shared/tf_teams.{h,cpp}` | `ShowTeamRow( bombDefuse, teamName, players )`: the scoreboard rule of the extra item below. |
| `server/user_messages.{h,cpp}` | `TFMission` (1 byte: 0 clear, 1 success, 2 failed). |
| `server/gamerules/tf_mode.cpp` | `OnRoundEnded` sends the result per player by team (bots skipped, Unassigned none) and logs `TFMISSION round=.. winner=.. success=.. failed=..`; the interim centre text of a win is gone, a draw keeps "Round draw" (no image); `TFMission` 0 to all at `GoLive`, `GoIdle` and the match end. |
| `client/hud_mission_result.cpp` (new), `client/hud.{h,cpp}`, `client/CMakeLists.txt` | `CHudMissionResult`: the `TFMission` handler, two textures loaded per `VidInit`, drawn white, opaque, centred, no fade, 5 s; bomb defuse only; test build: `tf_dev_mission <success\|failed\|off>`, `tf_dev_mission_shot <0\|1>` (a screenshot 1 s after a result arrives, for the two-client evidence). |
| `client/scoreboard.cpp` | bomb defuse always draws both team rows (Special Force, Rebel) with "N wins", also when a team has no player; classic unchanged. |
| `client/tf_bomb_selftest.cpp` | `TestMissionResultFor`, `TestMissionVisible`, `TestMissionPlacement`, `TestScoreboardTeamRows`. |
| `TACTICAL_FORCE.md` | "Bomb defuse: the mission-result image (P15h)" with the plugin table, and the scoreboard rows. |

## Changes (hl)

| File | Change |
|---|---|
| `scripts/import-dev-assets.bat` | block "mission result (P15h)": env `TF_TFM_TGA_DIR` (shared with P15g, default `...\cstrike\TFM_TGA`), all-or-nothing, 2 files, SHA-256 pinned (`MISSION_SUCCESS.tga` `99e9ae81...`, `MISSION_FAILED.tga` `3ab2afaa...`) -> `gfx\icons\missions\mission_success.tga` / `mission_failed.tga`; the file count 248 -> 250. Never committed. |
| gitlink `game/primext` | bumped to the new tag. |

Scoreboard extra (decided by the main session for the human, "the scoreboard with 2 teams"): `CHudScoreboard::Draw` takes its rows from the teams the server announced, and HL
hides a team with no player. In bomb defuse the two rows, Special Force then Rebel, are always drawn (the team table gets both names when missing), each with "N wins" in the
ping column; classic is unchanged.

Departures from the design text: none of substance. The "not overlapping P15g's rectangle" test checks the canvas against the top 10 % band (the notification) and the bottom 20 % (the clock),
because P15g's own rectangle is not merged yet.

No change to the FGD (no weapon). No back-weapon or ground data file. Database: none. Environment variables: `TF_TFM_TGA_DIR` (import script only, optional, shared with P15g). Existing tests touched: none.

## Test cases

`client/tf_bomb_selftest.cpp`: `TestMissionResultFor` (Rebel/Rebel win success, Rebel/SF win failed, SF/SF success, SF/Rebel failed, Unassigned none, draw none, none none, out of range none),
`TestMissionVisible` (0, 4.99 visible; 5.0, 6 hidden; negative hidden; NaN hidden), `TestMissionPlacement` (1600x900, 1920x1080, 1024x768, 640x480: centred, integer, inside the screen, 2:1,
clear of the top and bottom bands), `TestScoreboardTeamRows` (bomb defuse: both rows even with 0 players; classic: empty row hidden, populated row shown; unknown team name).

Logged runs (test build, own run dir `.tools/p15h/run`, ports 27915 / 27916, both windows 1600x900): bomb win and defuse win with a Rebel and an SF client (each sees its own image, winner
success, loser failed, screenshots from both clients at the same round end), a dead player of the winning team, a draw (no image, "Round draw"), the image cleared at the next round start,
an unassigned third client (none), the scoreboard with one empty team, SP `de_dust2_cz` (no `TFMISSION` line), real-build smoke (two rounds, no `Host_Error`).

## Result (implemented, fork PR #121, tag `tf-base-120`, fork master `771a1833`; merged before P15g, which merges fork master in and takes the next tag)

Test build and real build: both clean. Evidence in `.tools/p15h/` (logs and screenshots, not committed).

- Self-tests: `tf_bomb_selftest` 179 passed, 0 failed (28 new: `TestMissionResultFor`, `TestMissionVisible`, `TestMissionPlacement`, `TestScoreboardTeamRows`); `tf_mode_selftest` 75 / 0.
- Run A (host Rebel, second client Special Force, 1600x900 both): round 1 draw (centre text "Round draw", no image, `winner=draw`), round 2 explosion (`TFMISSION round=2 winner=rebel success=1 failed=1`, host success), round 3 defuse by the Special Force client (`bomb-defused`, host failed, defuser success), round 4 the planter killed after planting then the explosion (a dead winner gets success), round 5 Special Force eliminated.
- Run B (roles swapped, host Special Force, so the reliable host screenshots are the Special Force view): Special Force failed on a Rebel win, success on its own defuse, the image gone at the next round start (round delay 2 s), clock 2:30 shown.
- Run V (one player, Special Force empty): the Tab scoreboard shows "Special Force 0 / 0 0 wins" and "Rebel ... 1 win".
- Every `TFMISSION client result=` line is followed by `result=0` at the next round start (cleared); the winner / loser counts in the server log always match the teams.
- SP `de_dust2_cz`: `TFMODE singleplayer ... using classic`, no `TFMISSION round=` line.
- Real-build smoke (`mp_roundtime 1`, two clients, no dev command): two rounds ran, `TFMISSION` sent (host failed, the Special Force client success), no `Host_Error`.
- Import: `scripts\import-dev-assets.bat` copies both TGAs, hashes match the pins (249 of 250 files; the one skipped is the user-modified `fy_dust_c11`, the known mismatch).

Limits: a player cannot be Unassigned in a bomb-defuse game (the server auto-assigns a joiner), so the "no image for an unassigned player" case is covered by `TestMissionResultFor` and the code path only. The second client's own screenshots on one machine often did not get written, so both outcomes were shown from the host's view in runs A and B (the two roles swapped).
New test-build only: `tf_dev_mission`, `tf_dev_mission_shot <seconds>`, `tf_dev_round_when ... p2 <command>`.
