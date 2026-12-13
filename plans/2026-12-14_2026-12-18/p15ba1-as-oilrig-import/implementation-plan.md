# P15ba.1 implementation plan: as_oilrig and VIP assets, as_ maps play VIP-assassination team rounds

Developer, 2026-12-13. Approval: the human approved the requirement, the split and every design decision on 2026-12-13 ("Approve all") and delegated the plan gate;
the existing self-test changes of design section 8.2 were approved the same day. The plan follows `architecture-design.md` (status READY) exactly.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ba1-as-oilrig` from `tf-base-211`, PR into `master`, merge, tag `tf-base-212`.
- `hl`: `features/p15ba1-as-oilrig` (worktree `D:\big-projects\hl-p15ba1`, own `dist\x64` and `.tools`), PR into `main` bumping the `game/primext` gitlink to `tf-base-212`.
- No `redplane/mainui_cpp` change.

## Changes (fork, paths under `game/primext/`)
- `game_shared/tf_game_mode.{h,cpp}`: `Mode::VipAssassination = 5`; `FromSetting` words `vip` / `as` / `assassination`; `FromMapName` `as_` -> VipAssassination, `Missing::None`
  (`es_` keeps Classic + Escape); `HasTeams`, `PlaysTeamRounds` include it; SP downgrade to Classic; `Name` "vip-assassination"; header comment.
- `game_shared/tf_vip_rules.{h,cpp}` (new): `IsVipMapName`.
- `game_shared/tf_handshake.cpp`: `GameplayFor( VipAssassination )` = TeamRounds (otherwise it would fall to Deathmatch).
- `game_shared/tf_score_panel.cpp`: `kVipAssassination = 5` in `PanelFor` (as elimination) and `MiddleNumber`.
- `game_shared/tf_create_server.{h,cpp}`: `DefaultPlay::VipRounds`, label "VIP assassination", `DefaultPlayFor( as_ )`; `RoundsActive` follows.
- `server/gamerules/tf_vip_mode.{h,cpp}` (new): `CVipMode : CTeamRoundModeBase`, `tf_vip_mode::Create`, `RegisterCvars` (test commands); `tf_mode.h` `OnVipZoneTouch` hook; `tf_mode.cpp` Create + RegisterCvars call;
  `gamerules.cpp` the `TFMODE prefix=` line only for cs_ / es_.
- `server/entities/tf_vip_zone.cpp` (new, picked up by the entities glob): `func_vip_safetyzone` (trigger brush), `info_vip_start`; `tf_vip_zone::Count / Bounds / Start`; `TFVIP map ...` log from `CVipMode::OnLevelStart`.
- `server/tf_vip_test.cpp` (new, test build): `tf_test_vip status|zone|start`, `tf_dev_vip_draw`.
- `server/CMakeLists.txt`, `client/CMakeLists.txt`, `CMakeLists.txt` (menu target): new sources.
- `client/tf_vip_selftest.cpp` (new) registered from `client/hud_spread_debug.cpp` (where every other self-test is registered; the design said hud.cpp).
- Changed existing self-tests (approved, section 8.2): `client/tf_mode_selftest.cpp` (lines 78, 118 and the SP text), `client/tf_create_server_selftest.cpp` (lines 50-52, 66). Any other check pinning as_ = classic found by running every self-test before the change is listed in the PR.
- `client/hud_panels_selftest.cpp`: new cases for mode 5 (additions only).
- `TACTICAL_FORCE.md`: Game modes row + section "VIP assassination on as_ maps (P15ba)".

## Changes (hl)
- `scripts/import-dev-assets.bat`: `TF_CZ_ROOT`, the all-or-nothing as_oilrig unit (9 files), the VIP model row, the waypoint row (+ download URL echo), header/file total.
- `README.md` line (if it lists dev maps), gitlink bump, `plans/.../implementation-plan.md`, `plans/.../features.md` row if present.
- No FGD change (no weapon), no weapon/back/ground file, no version change.

## Test cases
`tf_vip_selftest` (new): TestVipMapName, TestVipModeResolve, TestVipCreateServer, TestVipAssetsInstalled (SKIP when the file is absent) exactly as design 8.1; `hud_panels_selftest` mode 5 cases;
`tf_mode_selftest` / `tf_create_server_selftest` updated rows. Also run `tf_nav_selftest`, `tf_handshake_selftest` and every other registered self-test for regressions.
Branches covered: every new branch in `FromSetting`, `FromMapName`, `Resolve`, `HasTeams`, `PlaysTeamRounds`, `Name`, `IsVipMapName` (nullptr, empty, path, case), `DefaultPlayFor`, `PanelFor`.

## Existing tests touched
The four rows of design 8.2 (approved). Nothing else deleted.

## Database / env
No database. New env var `TF_CZ_ROOT` (optional, default `C:\Games\Counter-Strike Condition Zero`), documented in the script header and README.

## Evidence
Design 8.3 items 1-6 (test build in the worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`), then a real-build smoke run.

## Results (2026-12-13)
- **PRs / tags:** fork `redplane/PrimeXT` PR #213 (merged, tag `tf-base-212`); hl PR `features/p15ba1-as-oilrig` bumps the gitlink to `tf-base-212`.
- **Deviation from the design (one, small):** `models\orange.mdl` is a split model: the engine appends `T` and loads `models\orangeT.mdl` for its textures. Without that file the renderer
  crashed on level load (`CStudioModelRenderer::SetupSubmodelVerts`, "Mod_LoadStudioModel: models/orange.mdl missing textures file"), so the all-or-nothing unit holds **10 files**
  (`orangeT.mdl`, SHA-256 `1af4daaf...ee35`, 153 804 bytes, was added) and the file total is **344**. The design said 9 / 343.
- **Other differences:** the self-test registration is in `client/hud_spread_debug.cpp` (where every self-test is registered), not `hud.cpp`; the server test commands register through
  `tf_vip_mode::RegisterCvars` (`tf_mode::RegisterCvars`), not `game.cpp`; the `TFVIP map zones=` line is logged by `CVipMode::OnLevelStart` so single-player (classic mode) does not print it
  (the test command `tf_test_vip status` shows zones and starts there too).
- **Self-tests (test build, `evidence/selftests-summary*.txt`):** `tf_vip_selftest` 19 passed, 0 failed, 0 skipped; `tf_mode_selftest` 178/0, `tf_create_server_selftest` 35/0, `tf_hud_selftest` 217/0 (baseline 215: two new cases);
  every other self-test has the same counts as the tf-base-211 baseline run on this machine. This machine's dist has failures that exist identically on tf-base-211 (`selftests-fails*.txt`, same 12 lines in both: minimap font, AWP / Scout / MP5 reload,
  shield idle, installed-model lengths; missing third-party downloads) and `tf_trigger_selftest` crashes (0xC0000409) in its MP5 burst test on both tf-base-211 and this branch (`log-trigger-baseline-tail.txt`), so it is not caused by this change.
- **Import (evidence 1):** worktree dist: the as_oilrig unit, `vip.mdl` and `as_oilrig.pwf` copied (hashes re-verified against the files on this machine; the waypoint was downloaded from
  `https://raw.githubusercontent.com/CCNHsK-Dev/SyPB_Waypoint/main/Waypoints/as_oilrig.pwf` to `%USERPROFILE%\Downloads`, SHA-256 `190e134f...1b17`). With `TF_CZ_ROOT` and `TF_NAV_WAYPOINT_DIR` set to bad paths
  (`import-bad-cz-root.log`): every missing file named, "as_oilrig skipped: ...", the VIP model row and the waypoint row (with the download URL) reported, the rest of the import completes (exit 7).
- **MP (evidence 3, `log-mp-extract.txt`):** `TFGAMERULES ... mode=vip-assassination source=prefix map=as_oilrig`, `TFVIP map zones=1 starts=1`, `TFNAV load map=as_oilrig nodes=487`, no `Host_Error`, no `Can't init func_vip_safetyzone`,
  round starts, `TFROUND end winner=rebel why=sf-eliminated` after `tf_bot_kill ct`; `tf_test_vip zone` = `mins=(1586 -494 -30) maxs=(1658 -363 70)`, `start` = `(144 104 -344)`.
- **Screenshots (evidence 4, `shots/`, 800x450 JPEG, checked by eye):** Rebel spawn (sky and the orange helicopter on its pad), Special Force spawn (corridor with a bot), the escape zone box (`tf_dev_vip_draw 1`, green beams) beside the helicopter, above the helicopter, sky, mission success after the wipe.
  Missing at load, all in the console: the six ambient sounds (`ambience/wind2`, `drips`, `rocket_groan1-3`, `apache/ap_rotor4`) = the design's follow-up task; no missing texture, model or sky. (Footstep and particle warnings are on every map of this install.)
- **SP (evidence 5, `log-sp-extract.txt`, `shots/sp-after-walk.jpg`):** `TFMODE singleplayer: vip-assassination is multiplayer only, using classic`, the player spawns and walks, no error.
- **Real build (evidence 6, `real-build-*-smoke-extract.txt`):** `scripts\build-game.bat x64` OK; SP and MP (+bots) `as_oilrig` load, mode lines as above, no `Host_Error`.
- **For P15ba.2:** `ITfGameMode::OnVipZoneTouch( CBasePlayer * )` is the hook the zone calls; `tf_vip_zone::Count / Bounds / StartCount / Start`; `CVipMode` has the task-2 spots marked (`OnVipZoneTouch`, `DecideRound`, `GetMissionFacts`).
  The info_vip_start sits at (144 104 -344), among the Special Force `info_player_start` points (z -344 / -612).
