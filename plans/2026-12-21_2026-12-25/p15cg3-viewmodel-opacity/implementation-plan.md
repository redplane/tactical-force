# P15cg.3: implementation plan

Task: `plans/2026-12-21_2026-12-25/p15cg3-viewmodel-opacity/` (description.txt, architecture-design.md D3.1 - D3.7). Approval: the human approved the requirement; the main session approved this plan in advance.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15cg3-viewmodel-opacity` from `tf-base-338`, PR #339 into `master`, tag `tf-base-339` after the merge.
- hl: `features/p15cg3-viewmodel-opacity` from `main` (renamed from `features/p15cg-ghost-hidden-bot-reroute`), bumps `game/primext` to `tf-base-339`, carries the P15cg planning files (goal, features, architecture, p15cg1..3 descriptions and designs), this plan and the evidence.

## Changes (fork)
- New: `game_shared/tf_viewmodel_opacity.{h,cpp}` (pure), `client/tf_viewmodel_opacity_client.{h,cpp}`, `client/tf_viewmodel_opacity_selftest.cpp`; both CMake lists.
- `game_shared/tf_ghost_rules.{h,cpp}` `ViewModelAmt`; `server/tf_ghost_server.{h,cpp}` `ViewModelAmt( pl )`.
- `server/client.cpp` (`UpdateClientData` writes `cd->vuser2.x`), `server/tf_spectate.cpp` (`FillClientData`: the watched player's code in the in-eye view, 0 in other spectator views), `server/tf_killcam_server.cpp` (the killer keeps his `renderAmt`).
- `client/entity.cpp` (`NoteServer`), `client/r_view.cpp` (`Apply` at the end of `V_CalcRefdef`), `client/tf_killcam_client.{h,cpp}` (`KillerViewAmt`, `KillerViewAmtNow`), `client/render/gl_studio_draw.cpp` (`DrawViewModel` skips the draw list at 0 %).
- `TACTICAL_FORCE.md`. No weapon, so no FGD / loadout / back / ground / ballistics rows. No cvar, no environment variable, no database, no `delta.lst`, no `tf_version.h`.

## Tests
New: `tf_viewmodel_opacity_selftest` (SelfAmt, Code, ForAmt, KillcamSample, ClientStore), `tf_ghost_selftest` `TestViewModelAmt`, `tf_killcam_selftest` `TestKillerViewAmt`, server `tf_test_ghost viewmodel`.
Existing tests touched: none.

## Results (test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, own dist, de_dust2_cz, `scripts\run.bat` 1600x900)
`evidence/`: `run-a.log` self-tests: viewmodel 19/0, ghost 75/0, killcam 307/0, `tf_test_ghost viewmodel` 7/0, `tf_test_ghost view` 18/0 (existing, unchanged).
- `run-b.log` + `shots/ghost-own-view-sheet.jpg`: Rebel host, knife / shield / flashbang: still 0 (nothing drawn, crosshair kept), walk 13, run 26, slash 26 then 0 one second later, shield and flashbang follow the same amounts (`TFVIEWMODEL opacity amt=...`).
- `run-c.log` + `shots/opaque-ineye-killcam-sheet.jpg` (top row): Special Force host, view model opaque (amt 255) still and walking.
- `run-d.log` (middle row): in-eye spectator of a Rebel bot ghost: `source=spectate` amt 0 still, 13 walking, 26 running.
- `run-e.log` (bottom row): kill cam of a ghost kill, killer walking: `source=killcam` amt 0 then 13, faded knife visible in S3.
- `run-sp.log` + `shots/singleplayer-opaque.jpg`: single-player, amt 255, unchanged.
- `smoke-real-build.txt`: real build, MP Ghost with 4 bots and single-player de_dust2_cz: quiet engine.log, no Host_Error.
- Bug found and fixed during evidence: `FillClientData` first zeroed the code before its early return, which made every non-spectator opaque; the zero now sits after the spectator check.
- Risk seen in the screenshots: at 5 - 10 % the faded arms are barely visible (as designed); no back-face problem noticed.
