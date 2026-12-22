# P15cc.2 implementation plan: the killer stays visible during the death hold

Design: `architecture-design.md` (approved). Multiplayer only. No database, no new environment variables.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cc2-killer-stays-visible` from tag `tf-base-309`; PR into `master`, merge, tag `tf-base-310`.
- hl: `features/p15cc2-killer-stays-visible` (worktree `D:\big-projects\hl-p15cc2`, own dist); PR into `main` bumping the `game/primext` gitlink, plus plan and evidence.

## Changes (fork `game/primext/`)
1. `game_shared/tf_killcam.h/.cpp`: add `bool HidesLiveEntities( bool hasView, bool final, bool playing, bool skipped, bool graceOn, float graceUntil, float now )`.
   Rule: no view -> grace only (`graceOn && now < graceUntil`); personal view -> `playing && !skipped`, else grace; final view -> `playing` (a skip still hides, F7), else grace.
2. `server/tf_killcam_server.cpp`:
   - `InKillcam( host )` returns `HidesLiveEntities( view used, build == 0, v.playing, v.skipped, g_grace.on, g_grace.until, time )`. Signature and the two callers (`AddToFullPack`, `tf_killcam_gate::DropsEntity`) unchanged.
   - Log `TFKILLCAM hold-live victim=<i> sent=<list> culled=<list>` once per 0.25 s while a viewer is in the hold (build set, not playing), only with `tf_killcam` on, both builds, `at_console`. The sent/culled lists need a per-frame record of what `AddToFullPack` returned for each player index, so it is filled in step 3 in both builds (a small array of the last-frame result, cheap).
   - Test build: stages `hold` and `hold hidden` of `tf_test_killcam` (`Cmd_Test_f`, `#ifdef TF_DEV_TESTS`), and `check` prints `TFKILLCAMTEST hold: ok` / `FAIL <what>`.
3. `server/client.cpp` `AddToFullPack`: record "player index N was sent to host this frame" (for the log and the `hold` test). Behaviour unchanged except via `InKillcam`.
4. `client/tf_killcam_selftest.cpp`: `TestHidesLive` (new, registered in the runner).
5. `TACTICAL_FORCE.md`: kill cam section: live entities are held back from the play start (P15cc.2), not from the death.
6. hl: `plans/2026-12-21_2026-12-25/p15cc2-killer-stays-visible/{implementation-plan.md,evidence/}`; gitlink bump.

No FGD, loadout, weapon, ballistics or asset change (not a weapon task).

## Test cases
`TestHidesLive` (every branch of `HidesLiveEntities`):
- no view, no grace -> false; no view, grace on and now < until -> true; no view, grace on and now == until / after -> false.
- personal, not playing (hold, stream) -> false; personal playing -> true; personal playing + skipped -> false; same with grace on and now < until -> true; grace expired -> false.
- final, not playing (pre-roll) -> false; final playing -> true; final playing + skipped -> true (F7); final no view in grace -> true until it runs out, then false.

`tf_test_killcam hold` (test build, staged scene, bot facing host): kill host; each server frame until `play`, the bot must have been sent and `InKillcam( host )` false; from `play`, `InKillcam` true. `TFKILLCAMTEST hold: ok` or `FAIL <what>`.
`tf_test_killcam hold hidden`: second bot behind a wall never sent during the hold.

Existing tests touched: none. Must still pass: `tf_test_killcam` stages `check`, `checkfinal`, `skip`, `live`, `voice`, the `GateOn` tests, and the existing client selftest suite.

## Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch folder, `+maxplayers 4`, TDM `tf_mode tdm`, agent run: no mouse capture)
- Human's repro: TDM, bot killer the host looks at: screenshot series every 0.25 s from the kill to the replay start, killer visible in each; `hold-live` and `TFKILLCAM play` lines.
- Human killer (second client), same series.
- FFA and one round mode (log lines), and `tf_killcam 0` (killer stays visible, no `TFKILLCAM start`); a suicide/fall case shows no hiding.
- Bot behind a wall absent from `sent`.
- Final kill cam sanity: pre-roll keeps the live view, play start hides it (log).
- Real-build smoke run (`scripts\smoke-map.bat`, quiet engine.log, no Host_Error).
- Both builds x64 clean: `scripts\build-game.bat x64` and `scripts\build-game.bat x64 test`.

## Decision needed
None blocking. Notes:
- The design's "final killcam viewer keeps the live view through the 1 s pre-roll" is a small visible change to the final kill cam; I read it as intended ("a death never hides a visible player"). Say so if you want the pre-roll kept hidden.
- `tf-base-309` was only in the main repo's tag list after `git fetch --tags`; I branch from it.

## Outcome (implemented)
Fork PR redplane/PrimeXT#311, merged, tag `tf-base-311` (tf-base-310 was taken by P15cc.6; rebased on it). Implemented as planned; changes beyond the plan:
- `NotePlayer( host, ent, PlayerNote )` in `tf_killcam_server` (called from `AddToFullPack`) feeds the `hold-live` log (sent / shadow / culled) and the test.
- Test stage arguments: `tf_test_killcam hold [hidden] [shots] [human]` (`shots`: the host takes a screenshot every 0.25 s of server time from the kill to the play start; `human`: the killer is the second human client), `checkhold`.
- The staged kill happens 1.5 s after the placement so P13q has settled the teleported bot's visibility; the hidden-bot spot must have no line from any of 9 eye points to 25 box points.
- Tests: `tf_killcam_selftest` 233 passed, 0 failed (new `TestHidesLive`, no existing test touched); `tf_test_killcam hold|hold hidden|checkhold` ok in TDM (bot killer, human killer with a second client), FFA, round mode (bomb-defuse); `check`, `skip`, `voice`, `checkfinal`, `suicide` + `checknone` unchanged and ok.
- Evidence (`evidence/`): `tdm-bot-series.jpg` (6 death-hold frames every 0.25 s with the killer, then 2 replay frames), `tdm-human-series.jpg` (human killer, 7 hold frames), `tdm-killcam0.jpg` (`tf_killcam 0`), logs per case (`TFKILLCAM hold-live ... sent=<killer>`, `play`, `hold counts botSent>0 botCulled=0 hiddenSent=0`).
- Real build: `scripts\smoke-map.bat de_dust2_cz 40` (logcheck OK) and a 100 s multiplayer listen run with bots on TDM: quiet engine.log, no Host_Error.
