# P15ca.16 implementation plan: team choice (developer, 2026-12-19)

Design: `architecture-design.md` (approved with T1 to T7 on 2026-12-19). No code written yet.

## Branches / PRs
- Worktree `D:\big-projects\hl-p15ca16` (does not exist yet: `git worktree add -b features/p15ca16-team-choice ../hl-p15ca16 main`, then init the `game/primext` submodule; own `dist`).
- Fork: branch `tf/p15ca16-team-choice` from tag `tf-base-284` -> PR into `redplane/PrimeXT` master -> merge -> tag `tf-base-285`.
- hl: PR `features/p15ca16-team-choice` -> `main` bumping the `game/primext` gitlink (+ README, this folder, evidence). Merges FIRST.

## Changes (paths under `game/primext/` unless noted)
1. `game_shared/tf_team_choice.{h,cpp}` NEW: pure helpers per design 3.1 (`Choice`, `Name`, `LogName`, `UserInfoValue`, `FromSaved`, `FromUserInfo`, `RowActiveForCreate`, `RowActiveForJoin`, `JoinTeamAllowed`).
2. `server/gamerules/tf_team_mode.{h,cpp}`: `AssignTeam` reads `_tfteam` from the user-info buffer for humans (log `TFTEAM assign ... why=choice|auto pref=`); `ClientCommand("jointeam")` refuses a human already on a team (message + `TFTEAM refuse`), bots / `RequestTeam` untouched. FFA and classic modes untouched.
3. `server/game.cpp`: test build only: cvar `tf_dev_team_change` (default 0) and command `tf_test_teamchoice <pref|jointeam|quota>`.
4. `game_shared/bot/tf_bot_quota.{h,cpp}`: append `playersRebel, playersSf` to `QuotaInput`; `removeTeam` uses them when sum > 0 (team with more players, tie -> old bot-count rule). `server/bot/tf_bot_manager.cpp` `Input()` fills them (humans + bots per team).
5. `menu/tf_create_server_menu.cpp`: "Team" drop-down after Map (10 rows, `kRowH` 52 -> 48), active for Default/TDM, grey style as Bot difficulty for FFA; `LoadSaved` reads `_tfteam`, `Start` writes it (Auto when greyed) before `map`; `State` `team=`; dev actions `team`, `opendrop team`, `click team`; draw order Team after Map, before Game play.
6. `menu/tf_join_server_menu.cpp`: "Team" drop-down right of the Mode filter, active by `RowActiveForJoin` for the selected row (refresh on selection / answer change); `Connect` sets `_tfteam` (Auto when greyed); log `TFJOIN team= active=`; dev `team`, `click team`, `state team=`.
7. `_tfteam` cvar registered in the menu with `FCVAR_USERINFO | FCVAR_ARCHIVE`, default 0 (also registered server-side/client-side only if needed so the user-info key exists in the real client; to verify while coding where `_tfver` is registered and mirror it).
8. CMake: `CMakeLists.txt` (menu sources), `server/CMakeLists.txt`, `client/CMakeLists.txt` add `tf_team_choice.cpp`; client adds `tf_team_choice_selftest.cpp`.
9. `client/tf_team_choice_selftest.cpp` NEW (see tests).
10. `TACTICAL_FORCE.md`: section "Team choice (P15ca.16)".
11. hl: `README.md` note, `evidence/`. No FGD, weapon, loadout, version or env-var change; no DB.

## Test cases
`tf_team_choice_selftest` (registered like the other `client/*_selftest.cpp`, test build):
- `Name` / `LogName` / `UserInfoValue`: each of Auto, Rebel, SpecialForce; `Count` and out-of-range -> "".
- `FromSaved`: "0","1","2"; "auto","REBEL","Special Force" (any case); "3", "", "junk", null -> false + Auto.
- `FromUserInfo`: "1" -> Rebel, "2" -> SF; "0", "", null, "3", " 1", "1x" -> Auto.
- `RowActiveForCreate`: Default true, TDM true, FFA false.
- `RowActiveForJoin`: every `tf_handshake::Gameplay` x answered/not answered (true only answered + BombDefuse, TeamRounds, TeamDeathmatch).
- `JoinTeamAllowed`: full 8-row truth table.
- `tf_bot::Quota` with `playersRebel/playersSf`: more Rebels -> removeTeam 1; more SF -> 2; tie -> bot-count rule; both 0 -> old result unchanged.
In-game staged `tf_test_teamchoice` (TDM `tf_mode tdm`, and bomb defuse): `pref` (host `_tfteam` and team match), `jointeam` (refused; team, frags, deaths unchanged; with `tf_dev_team_change 1` it works; bot still switches), `quota` (fill bots; team sizes differ by <= 1 after a human joins). Prints `TFTEAMCHOICETEST <stage>: ok|FAIL`.

Existing tests touched: none (quota fields appended, zero-default; the FFA jointeam and intermission tests unchanged). I will check whether any existing evidence/self-test script calls `jointeam` on a human in a team mode; if so it sets `tf_dev_team_change 1` in the script, not the test.

## Evidence (own dist, test build, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_INSTANCE` for the second client)
Create server screenshots (Team active Default/TDM, greyed FFA, list open; 1600x900); host Special Force on a `de_` map and in TDM; second client via Join server with Rebel; Join with an FFA row greyed; jointeam refused; fill-bot balance log; Auto unchanged; map change keeps choice; SP smoke; real-build smoke (`smoke-map.bat`, quiet engine.log). Never touching the human's `dist\x64` or running game.

## Questions
None blocking. One note: the design's "no team full refusal" (T5) combined with the lock means a player picking the fuller side can unbalance human-only servers; accepted per T5.

## Implementation notes (developer, 2026-12-19, after approval)

Deviations and findings, all inside the approved design:
- **Remembered value is its own cvar.** The archived preference is `ui_tf_team` (`tf_team_choice::kSavedCvar`); `_tfteam` is the hidden user-info key a server sees (`FCVAR_USERINFO` only, registered by the client DLL and both screens). Reason found in the evidence runs: an ARCHIVED user-info cvar is loaded from `config.cfg` before its registration, so the engine holds the value in the cvar but not in the user info, and a later `Set` to the same value is a no-op: the server never saw the choice. Not archiving `_tfteam` (always `0` at start, set to the real choice before Start / Connect) removes the case. Create server and Join server read and write `ui_tf_team` (T2 unchanged for the player).
- **Join row sits at x 640 (label) / 715 (drop-down)** beside the Mode filter; it is active when the selected row is not pending and its game play is Bomb defuse, Team rounds or Team Deathmatch (the Greyed version state still counts as answered).
- **Quota fallback:** if the larger team has no bot (all humans), any bot goes (second pass of the removal loop), so the quota never stalls.
- **Test aids (test build only):** `tf_dev_createserver okexec <cfg>` (runs a config right after the map command; the queued map start otherwise runs after the rest of an evidence script), `tf_dev_joinserver console 1` (the Join connect is queued behind the script), `tf_test_teamchoice pref|jointeam [n] snap|check|quota`; `tf_bot_manager::TeamPlayers` gives the quota stage the same counts the bot quota uses. `JoinProceed` now calls `Connect( !m_fromConsole )`, a no-op in the real build (`m_fromConsole` is only set by the test build).
- **No existing test changed.** New: `tf_team_choice_selftest` (30 checks).

## Evidence (folder `evidence/`)
- `create_server_team_list_open.png` (Team list open), `create_server_default_special_force.png`, `create_server_ffa_team_greyed.png`, `join_server_team_rebel_final_layout.png` (Join server, Team Rebel beside Mode).
- `mp_log_excerpt.txt`: host Special Force (Create server, Default, de_dust2_cz, fill bots), second client via Join server with Rebel: `TFTEAM assign player=8 team=rebel why=choice pref=1`, `TFBOT kick ... team=rebel` (a Rebel bot removed for the Rebel human), quota 4/3 after the join and after a map change, `jointeam` refused for both humans (team, frags, deaths unchanged), `tf_dev_team_change 1` lets `tf_test_eye team` change the team.
- `tdm_engine.log.txt`: Team Deathmatch host Rebel (`why=choice pref=1`, jointeam refused). FFA run: `_tfteam 0` sent (row greyed), `jointeam` answers "no teams in free-for-all".
- `selftests_sp_engine.log.txt`: the four selftests (30 / 993 / 71 / 19 passed, 0 failed) and the single-player run (`tf_test_teamchoice pref` prints FAIL there: no teams in single-player, nothing else changes).
- `p15ca16_*.cfg`: the scripts (host, client, selftests, TDM, FFA).
- Real build: `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights` -> logcheck OK, exit 0.
