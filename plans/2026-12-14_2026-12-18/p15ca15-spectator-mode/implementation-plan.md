# P15ca.15 Spectator mode: implementation plan

Status: PLAN, awaiting approval. No code written. Design: `architecture-design.md` (human approved 2026-12-19, all defaults S1-S9, and the 8.2 test change: Create Server plan 6 -> 7 settings).

## Branch / worktree
- Worktree `D:\big-projects\hl-p15ca15` (created now), hl branch `features/p15ca15-spectator-mode` from `main`; fork branch `tf/p15ca15-spectator-mode` from `tf-base-284` (checked out in `game/primext`).
- Merge order: **after P15ca.16** (tag `tf-base-285`). Before the fork PR: rebase the fork branch on `tf-base-285` (conflicts expected in `menu/tf_create_server_menu.cpp`, `TACTICAL_FORCE.md`, CMake lists: keep both rows, `kRowH` 48, final form order of description.txt) and the hl branch on the `.16` branch. Fork PR -> merge -> tag `tf-base-286` -> hl PR bumping the gitlink (target `main`, or stacked on `features/p15ca16-team-choice` if that is unmerged).
- Leave the killcam hook: `tf_spectate_rules::StartDue( now, diedAt, holdUntil )` with `holdUntil` = 0 passed by this task.

## Changes (fork, `game/primext/`)
New:
- `game_shared/tf_spectate_rules.{h,cpp}`: pure rules of design 5.1 (Setting, View, FromCvar, CvarValue, ObsMode, NextView, Applies, StartDue, MayWatch, FirstTarget, NextTarget, SwitchAfterDeath, constants 3 s / 2 s).
- `server/tf_spectate.{h,cpp}`: design 5.2 (RegisterCvars `tf_spectate_mode`, MayStart, Start, Think, Stop, IsSpectating, FillClientData, OnDisconnect, test-build `tf_test_spectate` stages setup / cycle / check / targetdeath / roundend). Log lines `TFSPECTATE start|target|view|stop` (both builds), `refused` (test build).
- `client/tf_spectate_client.{h,cpp}` (TFSpec handler, WatchesInEye, Target, View, Setting), `client/hud_spectate.cpp` (bottom bar, S7).
- `client/tf_spectate_selftest.cpp` (`tf_spectate_selftest`, test build).
Changed:
- `server/player.{h,cpp}`: `PlayerDeathThink` start rule before the `StartDeathCam` branch (human, not FAKECLIENT, dead, `!FPlayerCanRespawn`, `Applies( mode kind )`, `StartDue( now, m_flTfDiedAt, 0 )`; late joiner starts at once); `PostThink` calls `Think` for a spectator; `Spawn` calls `Stop`.
- `server/client.cpp`: `UpdateClientData` -> `FillClientData` (view model, weaponanim, fov of the target, in-eye only); `ClientDisconnect` -> `OnDisconnect`.
- `server/user_messages.{h,cpp}`: `gmsgTFSpec` (3 bytes). `server/game.cpp`: cvar + dev command registration.
- `client/r_view.cpp` spectator branch after the intermission branch (in-eye / chase / roam); `client/entity.cpp` hides the watched player in first person; `client/events/base_game_event.cpp` `IsLocal` treats the watched player's events as local; `client/hud.{h,cpp}`, `client/hud_redraw.cpp` bar element.
- `game_shared/tf_create_server.{h,cpp}`: `Spectate` enum, `SpectateName/Setting/FromSaved`, `kDefaultSpectate`, `GameForm::spectate`, `PlanGame` appends `tf_spectate_mode` last (after `tf_bot_difficulty`) for every game play.
- `menu/tf_create_server_menu.cpp`: "Spectate" `CTFDropDownStr` (3 items, registered in `m_drops` as `spectate`, added before `botDiff`), cvar `ui_tf_cs_spectate` (archive), LoadSaved / SaveChoices / Start / State (`spectate=`), dev actions `spectate <name>`, `opendrop spectate`, `click spectate`; row after Rounds / Time limit; `kRowH` 48.
- `client/tf_create_server_selftest.cpp`: new cases + the approved assertion change (line ~256: `settings.size() == 7`, `names[]` gains `"tf_spectate_mode"`, loop bound 7). No other existing test touched.
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: new sources. `TACTICAL_FORCE.md`: section "Spectator mode (P15ca.15)".
- No weapon, so no FGD / catalogue / back / ground rows. No database, no new environment variable. `tf_version.h` untouched.
hl repo: `README.md` (spectator mode + cvar line), this task folder, `evidence/`, gitlink bump.

## Test cases
`tf_spectate_selftest` (test build, new file): FromCvar (team/all/free, upper case, empty, null, junk -> TeamLocked); CvarValue round trip; ObsMode per view; NextView per setting (Roam only in FreeLook, DeathView -> InEye); Applies per game mode (3 true, others false); StartDue (before 3 s, exactly 3 s, after, holdUntil later than 3 s, holdUntil 0); MayWatch matrix (3 settings x own / enemy / team 0 x alive / dead); FirstTarget (killer allowed, killer enemy under TeamLocked -> nearest teammate, killer dead, none -> 0, bot candidate allowed); NextTarget (forward, backward, wrap both ways, skip dead, skip forbidden, single candidate, current not in list, none -> 0, scoreboard order team then index); SwitchAfterDeath (before, at, after 2 s).
`tf_create_server_selftest` (added): SpectateName / SpectateSetting / SpectateFromSaved (names, settings, case, junk, null); PlanGame carries `tf_spectate_mode` as the last setting for each game play and each Spectate value; default form -> "team".
Staged `tf_test_spectate` (test build, bomb defuse `de_` and team rounds `cs_`, each setting): setup, cycle, check (no enemy under team, enemy under all, roam only under free), targetdeath (2 s switch), roundend (spectator respawns, flags cleared).
Evidence (test build, own dist, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`): per section 8.3 of the design (Create Server Spectate list at 1600x900 and 1280x1024 with 11 rows after rebase; per setting first person with view model and a shot, chase, roam, `tf_anti_wallhack_debug 2` from target eye, target-death switch, round restart; second client TF_INSTANCE; TDM / FFA no spectating; SP unchanged) and a real-build smoke run (`smoke-map.bat`, quiet engine.log, no Host_Error); every existing self-test suite passes.

## Existing tests touched
One, human-approved: `PlanGame: Default settings in order, no limits` in `client/tf_create_server_selftest.cpp` (6 -> 7 settings, names list). Nothing else.

## Risks / notes
- Server-side spectator via `PFLAG_OBSERVER` + origin = target eye each PostThink: relies on stock `PM_SpectatorMove` and `iuser1/iuser2` already copied client-side; will verify on the first build before layering the HUD.
- Build and first-person view model on the client (cd->viewmodel for a spectator, local-event treatment) are the highest-risk parts; I will prove them with screenshots early.

## Questions
None blocking.

## Implementation notes (deviations found while building, 2026-12-19)
- `TFSpec` is 4 bytes (view, target, setting, target health): the bar shows his health.
- A spectator's own entity has `modelindex` 0, so stock `AddToFullPack` never sent it and the client never got its observer fields (`HUD_TxferLocalOverrides`); `AddToFullPack` now sends the host's own entity while he spectates (`server/client.cpp`).
- `CL_IsDead()` (input.cpp) is false while an observer mode is set, so the free camera is steerable and the view model is drawn (the renderer skips it for a dead player); the dead-player scoreboard (scoreboard.cpp) is shown by Tab only while spectating.
- `game_dir/delta.lst`: clientdata `iuser2` 5 -> 6 bits (the watched player index goes up to 32).
- `m_afButtonLast` is kept in the spectator branch of `PostThink` (the early return would skip it and every PreThink would see a new press).
- A late joiner who waits for the next round is killed by the round mode and uses the same 3 s start (no special "at once" path).
- The `holdUntil` hook (killcam end) is `tf_spectate::MayStart( pl, holdUntil )` -> `tf_spectate_rules::StartDue`; `PlayerDeathThink` passes 0.
- The Spectate drop-down is added to the form AFTER Bot difficulty (the file's draw rule: a list draws over the controls added before it), not before as the design text said.
